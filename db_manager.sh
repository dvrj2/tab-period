#!/bin/bash

# =============================================================================
# SCRIPT: Gerenciador de Banco de Dados - Tabela Periódica
# DESCRIÇÃO: CRUD para elementos químicos
# VERSÃO: 1.0
# =============================================================================

# Configurações
DB_FILE="../data/elementos.db"
BACKUP_DIR="../data/backups"

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Função para criar backup
create_backup() {
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_file="${BACKUP_DIR}/elementos_${timestamp}.db"
    
    mkdir -p "$BACKUP_DIR"
    
    if cp "$DB_FILE" "$backup_file"; then
        echo "${GREEN}[SUCESSO] Backup criado: $backup_file${NC}"
        return 0
    else
        echo "${RED}[ERRO] Falha ao criar backup${NC}"
        return 1
    fi
}

# Função para validar formato de elemento
validate_element_format() {
    local element="$1"
    
    # Verificar se tem exatamente 6 campos separados por ':'
    local field_count=$(echo "$element" | tr ':' '\n' | wc -l)
    
    if [[ $field_count -ne 6 ]]; then
        echo "${RED}[ERRO] Formato inválido. Use: nome:simbolo:numero:massa:raio:categoria${NC}"
        return 1
    fi
    
    # Extrair campos
    IFS=':' read -r name symbol atomic_num mass radius category <<< "$element"
    
    # Validações específicas
    if [[ -z "$name" || -z "$symbol" || -z "$atomic_num" || -z "$mass" || -z "$radius" || -z "$category" ]]; then
        echo "${RED}[ERRO] Todos os campos são obrigatórios${NC}"
        return 1
    fi
    
    # Verificar se número atômico é numérico
    if ! [[ "$atomic_num" =~ ^[0-9]+$ ]]; then
        echo "${RED}[ERRO] Número atômico deve ser um número inteiro${NC}"
        return 1
    fi
    
    # Verificar se massa e raio são numéricos (podem ter decimais)
    if ! [[ "$mass" =~ ^[0-9]+\.?[0-9]*$ ]] || ! [[ "$radius" =~ ^[0-9]+\.?[0-9]*$ ]]; then
        echo "${RED}[ERRO] Massa e raio devem ser números${NC}"
        return 1
    fi
    
    return 0
}

# Função para adicionar elemento
add_element() {
    echo "${CYAN}=== ADICIONAR NOVO ELEMENTO ===${NC}"
    echo
    
    read -p "Nome do elemento: " name
    read -p "Símbolo químico: " symbol
    read -p "Número atômico: " atomic_num
    read -p "Massa atômica: " mass
    read -p "Raio iônico (Å): " radius
    read -p "Categoria: " category
    
    local new_element="${name}:${symbol}:${atomic_num}:${mass}:${radius}:${category}"
    
    # Validar formato
    if ! validate_element_format "$new_element"; then
        return 1
    fi
    
    # Verificar se elemento já existe (por símbolo)
    if grep -q "^[^:]*:${symbol}:" "$DB_FILE" 2>/dev/null; then
        echo "${RED}[ERRO] Elemento com símbolo '$symbol' já existe${NC}"
        return 1
    fi
    
    # Criar backup antes de modificar
    if ! create_backup; then
        echo "${RED}[ERRO] Falha ao criar backup. Operação cancelada.${NC}"
        return 1
    fi
    
    # Adicionar elemento
    echo "$new_element" >> "$DB_FILE"
    echo "${GREEN}[SUCESSO] Elemento '$name' adicionado com sucesso!${NC}"
}

# Função para listar elementos
list_elements() {
    echo "${CYAN}=== ELEMENTOS NO BANCO DE DADOS ===${NC}"
    echo
    
    if [[ ! -f "$DB_FILE" ]]; then
        echo "${RED}[ERRO] Arquivo de banco não encontrado: $DB_FILE${NC}"
        return 1
    fi
    
    printf "${YELLOW}%-15s | %-4s | %-4s | %-10s | %-8s | %-20s${NC}\n" \
           "Nome" "Simb" "Z" "Massa" "Raio" "Categoria"
    echo "----------------|------|------|------------|----------|----------------------"
    
    local count=0
    while IFS=':' read -r name symbol atomic_num mass radius category; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        printf "%-15s | %-4s | %-4s | %-10s | %-8s | %-20s\n" \
               "$name" "$symbol" "$atomic_num" "$mass" "$radius" "$category"
        ((count++))
    done < "$DB_FILE"
    
    echo
    echo "${BLUE}Total de elementos: $count${NC}"
}

# Função para buscar elemento
search_element() {
    echo "${CYAN}=== BUSCAR ELEMENTO ===${NC}"
    echo
    
    read -p "Digite o nome ou símbolo do elemento: " search_term
    
    if [[ -z "$search_term" ]]; then
        echo "${RED}[ERRO] Termo de busca não pode estar vazio${NC}"
        return 1
    fi
    
    local found=false
    
    while IFS=':' read -r name symbol atomic_num mass radius category; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        # Busca case-insensitive
        if [[ "${name,,}" == "${search_term,,}" ]] || [[ "${symbol,,}" == "${search_term,,}" ]]; then
            echo "${GREEN}=== ELEMENTO ENCONTRADO ===${NC}"
            echo "${BLUE}Nome:${NC}           $name"
            echo "${BLUE}Símbolo:${NC}        $symbol"
            echo "${BLUE}Número Atômico:${NC} $atomic_num"
            echo "${BLUE}Massa Atômica:${NC}  $mass u"
            echo "${BLUE}Raio Iônico:${NC}    $radius Å"
            echo "${BLUE}Categoria:${NC}      $category"
            found=true
            break
        fi
    done < "$DB_FILE"
    
    if [[ "$found" == false ]]; then
        echo "${RED}[ERRO] Elemento '$search_term' não encontrado${NC}"
        return 1
    fi
}

# Função para remover elemento
remove_element() {
    echo "${CYAN}=== REMOVER ELEMENTO ===${NC}"
    echo
    
    read -p "Digite o símbolo do elemento a ser removido: " symbol
    
    if [[ -z "$symbol" ]]; then
        echo "${RED}[ERRO] Símbolo não pode estar vazio${NC}"
        return 1
    fi
    
    # Verificar se elemento existe
    if ! grep -q "^[^:]*:${symbol}:" "$DB_FILE" 2>/dev/null; then
        echo "${RED}[ERRO] Elemento com símbolo '$symbol' não encontrado${NC}"
        return 1
    fi
    
    # Criar backup
    if ! create_backup; then
        echo "${RED}[ERRO] Falha ao criar backup. Operação cancelada.${NC}"
        return 1
    fi
    
    # Confirmar remoção
    echo "${YELLOW}Tem certeza que deseja remover o elemento '$symbol'? (s/N)${NC}"
    read -r confirmation
    
    if [[ "${confirmation,,}" == "s" ]]; then
        # Remover elemento
        grep -v "^[^:]*:${symbol}:" "$DB_FILE" > "${DB_FILE}.tmp" && mv "${DB_FILE}.tmp" "$DB_FILE"
        echo "${GREEN}[SUCESSO] Elemento '$symbol' removido com sucesso!${NC}"
    else
        echo "${YELLOW}[INFO] Operação cancelada${NC}"
    fi
}

# Função para exibir estatísticas
show_stats() {
    echo "${CYAN}=== ESTATÍSTICAS DO BANCO ===${NC}"
    echo
    
    if [[ ! -f "$DB_FILE" ]]; then
        echo "${RED}[ERRO] Arquivo de banco não encontrado${NC}"
        return 1
    fi
    
    local total_elements=$(grep -v '^#' "$DB_FILE" | grep -v '^$' | wc -l)
    local categories=$(grep -v '^#' "$DB_FILE" | grep -v '^$' | cut -d':' -f6 | sort | uniq -c | sort -nr)
    
    echo "${BLUE}Total de elementos:${NC} $total_elements"
    echo
    echo "${BLUE}Distribuição por categoria:${NC}"
    echo "$categories"
    echo
    
    local db_size=$(du -h "$DB_FILE" 2>/dev/null | cut -f1)
    echo "${BLUE}Tamanho do arquivo:${NC} $db_size"
    
    if [[ -d "$BACKUP_DIR" ]]; then
        local backup_count=$(ls -1 "$BACKUP_DIR"/*.db 2>/dev/null | wc -l)
        echo "${BLUE}Backups disponíveis:${NC} $backup_count"
    fi
}

# Menu principal
show_menu() {
    echo "${CYAN}================================================================${NC}"
    echo "${CYAN}           GERENCIADOR DE BANCO - TABELA PERIÓDICA            ${NC}"
    echo "${CYAN}================================================================${NC}"
    echo
    echo "${YELLOW}1.${NC} Adicionar elemento"
    echo "${YELLOW}2.${NC} Listar todos os elementos"
    echo "${YELLOW}3.${NC} Buscar elemento"
    echo "${YELLOW}4.${NC} Remover elemento"
    echo "${YELLOW}5.${NC} Exibir estatísticas"
    echo "${YELLOW}6.${NC} Criar backup manual"
    echo "${YELLOW}0.${NC} Sair"
    echo
}

# Função principal
main() {
    # Verificar se arquivo de banco existe
    if [[ ! -f "$DB_FILE" ]]; then
        echo "${YELLOW}[AVISO] Arquivo de banco não encontrado. Criando...${NC}"
        mkdir -p "$(dirname "$DB_FILE")"
        touch "$DB_FILE"
        echo "# Banco de Dados - Tabela Periódica" > "$DB_FILE"
        echo "# Formato: nome:simbolo:numero_atomico:massa_atomica:raio_ionico:categoria" >> "$DB_FILE"
        echo "" >> "$DB_FILE"
    fi
    
    while true; do
        clear
        show_menu
        
        read -p "Escolha uma opção: " choice
        echo
        
        case $choice in
            1) add_element ;;
            2) list_elements ;;
            3) search_element ;;
            4) remove_element ;;
            5) show_stats ;;
            6) create_backup ;;
            0) 
                echo "${GREEN}Saindo...${NC}"
                exit 0
                ;;
            *)
                echo "${RED}[ERRO] Opção inválida!${NC}"
                ;;
        esac
        
        echo
        read -p "Pressione ENTER para continuar..."
    done
}

# Executar se chamado diretamente
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
