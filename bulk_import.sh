#!/bin/bash

# =============================================================================
# SCRIPT: Importacao em Lote de Elementos
# DESCRIÇÃO: Adiciona multiplos elementos de uma vez
# =============================================================================

DB_FILE="data/elementos.db"
IMPORT_FILE="data/elementos_completos.txt"

# Cores
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Função para criar backup
create_backup() {
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_file="data/backups/elementos_${timestamp}.db"
    
    mkdir -p "data/backups"
    
    if cp "$DB_FILE" "$backup_file"; then
        echo -e "${GREEN}[BACKUP] Criado: $backup_file${NC}"
        return 0
    else
        echo -e "${RED}[ERRO] Falha ao criar backup${NC}"
        return 1
    fi
}

# Função para validar linha
validate_line() {
    local line="$1"
    local line_number="$2"
    
    # Pular comentários e linhas vazias
    [[ "$line" =~ ^#.*$ ]] || [[ -z "$line" ]] && return 0
    
    # Verificar formato
    local field_count=$(echo "$line" | tr ':' '\n' | wc -l)
    if [[ $field_count -ne 6 ]]; then
        echo -e "${RED}[ERRO] Linha $line_number: Formato invalido${NC}"
        echo "       Esperado: nome:simbolo:numero:massa:raio:categoria"
        echo "       Recebido: $line"
        return 1
    fi
    
    # Extrair campos
    IFS=':' read -r name symbol atomic_num mass radius category <<< "$line"
    
    # Validar campos obrigatórios
    if [[ -z "$name" || -z "$symbol" || -z "$atomic_num" || -z "$mass" || -z "$radius" || -z "$category" ]]; then
        echo -e "${RED}[ERRO] Linha $line_number: Campos vazios nao permitidos${NC}"
        return 1
    fi
    
    # Validar número atômico
    if ! [[ "$atomic_num" =~ ^[0-9]+$ ]]; then
        echo -e "${RED}[ERRO] Linha $line_number: Numero atomico deve ser inteiro${NC}"
        return 1
    fi
    
    # Validar massa e raio
    if ! [[ "$mass" =~ ^[0-9]+\.?[0-9]*$ ]] || ! [[ "$radius" =~ ^[0-9]+\.?[0-9]*$ ]]; then
        echo -e "${RED}[ERRO] Linha $line_number: Massa e raio devem ser numeros${NC}"
        return 1
    fi
    
    # Verificar se elemento já existe
    if grep -q "^[^:]*:${symbol}:" "$DB_FILE" 2>/dev/null; then
        echo -e "${YELLOW}[AVISO] Linha $line_number: Elemento '$symbol' ja existe - pulando${NC}"
        return 2
    fi
    
    return 0
}

# Função principal de importação
import_elements() {
    if [[ ! -f "$IMPORT_FILE" ]]; then
        echo -e "${RED}[ERRO] Arquivo de importacao nao encontrado: $IMPORT_FILE${NC}"
        echo -e "${BLUE}[INFO] Certifique-se de que o arquivo existe${NC}"
        return 1
    fi
    
    echo -e "${CYAN}================================================================${NC}"
    echo -e "${CYAN}           IMPORTACAO EM LOTE DE ELEMENTOS QUIMICOS            ${NC}"
    echo -e "${CYAN}================================================================${NC}"
    echo
    
    # Criar backup
    if ! create_backup; then
        echo -e "${RED}[ERRO] Falha ao criar backup. Importacao cancelada.${NC}"
        return 1
    fi
    
    local total_lines=0
    local valid_lines=0
    local imported_lines=0
    local skipped_lines=0
    local error_lines=0
    
    # Primeira passagem: validação
    echo -e "${YELLOW}[INFO] Validando arquivo...${NC}"
    while IFS= read -r line; do
        ((total_lines++))
        
        validate_line "$line" "$total_lines"
        local result=$?
        
        case $result in
            0) 
                # Linha válida ou comentário
                [[ ! "$line" =~ ^#.*$ ]] && [[ -n "$line" ]] && ((valid_lines++))
                ;;
            1) ((error_lines++)) ;;
            2) ((skipped_lines++)) ;;
        esac
    done < "$IMPORT_FILE"
    
    echo
    echo -e "${BLUE}Resumo da validacao:${NC}"
    echo "  Total de linhas: $total_lines"
    echo "  Linhas validas: $valid_lines"
    echo "  Linhas com erro: $error_lines"
    echo "  Elementos existentes: $skipped_lines"
    echo
    
    if [[ $error_lines -gt 0 ]]; then
        echo -e "${RED}[ERRO] Corrija os erros antes de continuar${NC}"
        return 1
    fi
    
    if [[ $valid_lines -eq 0 ]]; then
        echo -e "${YELLOW}[AVISO] Nenhum elemento novo para importar${NC}"
        return 0
    fi
    
    # Confirmar importação
    echo -e "${YELLOW}Deseja continuar com a importacao de $valid_lines elementos? (s/N)${NC}"
    read -r confirmation
    
    if [[ "${confirmation,,}" != "s" ]]; then
        echo -e "${YELLOW}[INFO] Importacao cancelada${NC}"
        return 0
    fi
    
    # Segunda passagem: importação
    echo -e "${BLUE}[INFO] Importando elementos...${NC}"
    local line_number=0
    
    while IFS= read -r line; do
        ((line_number++))
        
        # Pular comentários e linhas vazias
        [[ "$line" =~ ^#.*$ ]] || [[ -z "$line" ]] && continue
        
        # Verificar se não existe (validação já foi feita)
        IFS=':' read -r name symbol _ _ _ _ <<< "$line"
        if ! grep -q "^[^:]*:${symbol}:" "$DB_FILE" 2>/dev/null; then
            echo "$line" >> "$DB_FILE"
            echo -e "${GREEN}[OK] $name ($symbol) importado${NC}"
            ((imported_lines++))
        fi
    done < "$IMPORT_FILE"
    
    echo
    echo -e "${GREEN}================================================================${NC}"
    echo -e "${GREEN}                    IMPORTACAO CONCLUIDA!                     ${NC}"
    echo -e "${GREEN}================================================================${NC}"
    echo -e "${BLUE}Elementos importados: $imported_lines${NC}"
    echo -e "${BLUE}Total no banco agora: $(grep -v '^#' "$DB_FILE" | grep -v '^$' | wc -l)${NC}"
}

# Função para mostrar ajuda
show_help() {
    echo -e "${CYAN}================================================================${NC}"
    echo -e "${CYAN}              IMPORTACAO EM LOTE - AJUDA                       ${NC}"
    echo -e "${CYAN}================================================================${NC}"
    echo
    echo -e "${YELLOW}USO:${NC} $0 [OPCAO]"
    echo
    echo -e "${YELLOW}OPCOES:${NC}"
    echo "  (sem opcao)  Importar elementos do arquivo"
    echo "  --help       Exibir esta ajuda"
    echo "  --status     Verificar status do banco"
    echo
    echo -e "${YELLOW}ARQUIVOS:${NC}"
    echo "  Banco de dados: $DB_FILE"
    echo "  Arquivo de importacao: $IMPORT_FILE"
    echo
}

# Função para mostrar status
show_status() {
    echo -e "${CYAN}================================================================${NC}"
    echo -e "${CYAN}                    STATUS DO BANCO                           ${NC}"
    echo -e "${CYAN}================================================================${NC}"
    echo
    
    if [[ -f "$DB_FILE" ]]; then
        local current_elements=$(grep -v '^#' "$DB_FILE" | grep -v '^$' | wc -l)
        echo -e "${GREEN}Banco de dados: EXISTE${NC}"
        echo -e "${BLUE}Elementos atuais: $current_elements${NC}"
    else
        echo -e "${RED}Banco de dados: NAO EXISTE${NC}"
    fi
    
    if [[ -f "$IMPORT_FILE" ]]; then
        local import_elements=$(grep -v '^#' "$IMPORT_FILE" | grep -v '^$' | wc -l)
        echo -e "${GREEN}Arquivo de importacao: EXISTE${NC}"
        echo -e "${BLUE}Elementos para importar: $import_elements${NC}"
    else
        echo -e "${RED}Arquivo de importacao: NAO EXISTE${NC}"
    fi
    
    echo
}

# Menu principal
main() {
    case "${1:-}" in
        --help|-h)
            show_help
            ;;
        --status|-s)
            show_status
            ;;
        *)
            import_elements
            ;;
    esac
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
