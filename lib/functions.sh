#!/bin/bash

# =============================================================================
# BIBLIOTECA: Funções da Tabela Periódica
# DESCRIÇÃO: Contém todas as funções para manipulação e exibição dos elementos
# =============================================================================

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# =============================================================================
# FUNÇÕES DE BUSCA
# =============================================================================

# Listar elementos por família - Versão Simplificada (apenas símbolos)
list_by_family_simple() {
    local family="$1"
    local count=0
    local elements=()
    
    # Validar família
    case "$family" in
        metal_alcalino|metal_alcalino_terroso|metal_transicao|metal|semimetal|nao_metal|halogenio|gas_nobre|lantanideo|actinideo)
            # Família válida, continuar
            ;;
        *)
            echo "ERRO: Família '$family' não reconhecida" >&2
            return 1
            ;;
    esac
    
    # Coletar elementos da família
    while IFS=':' read -r name symbol atomic_num mass radius category config; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        if [[ "$category" == "$family" ]]; then
            elements+=("$symbol:$atomic_num")
            ((count++))
        fi
    done < "$DB_FILE"
    
    # Verificar se encontrou elementos
    if [[ $count -eq 0 ]]; then
        return 1
    fi
    
    # Ordenar elementos por número atômico
    IFS=$'\n' sorted_elements=($(sort -t: -k2 -n <<<"${elements[*]}"))
    unset IFS
    
    # Exibir apenas os símbolos (um por linha ou em linha única)
    for element in "${sorted_elements[@]}"; do
        IFS=':' read -r symbol atomic_num <<< "$element"
        echo "$symbol"
    done
}

# Buscar elemento por nome
search_by_name() {
    local search_name="$1"
    local found=false
    
    while IFS=':' read -r name symbol atomic_num mass radius category config; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        # Busca case-insensitive
        if [[ "${name,,}" == "${search_name,,}" ]]; then
            display_element_info "$name" "$symbol" "$atomic_num" "$mass" "$radius" "$category" "$config"
            found=true
            break
        fi
    done < "$DB_FILE"
    
    if [[ "$found" == false ]]; then
        echo -e "${RED}ERRO: Elemento '$search_name' não encontrado${NC}"
        return 1
    fi
}

# Buscar elemento por símbolo com sub-opções
search_by_symbol() {
    local search_symbol="$1"
    local verbose="$2"
    local found=false
    
    while IFS=':' read -r name symbol atomic_num mass radius category config; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        if [[ "$symbol" == "$search_symbol" ]]; then
            if [[ "$verbose" == "-v" ]]; then
                # Modo verbose - mostrar informações completas
                display_element_info "$name" "$symbol" "$atomic_num" "$mass" "$radius" "$category" "$config"
            else
                # Modo simples - apenas massa atômica
                echo "$mass"
            fi
            found=true
            break
        fi
    done < "$DB_FILE"
    
    if [[ "$found" == false ]]; then
        if [[ "$verbose" == "-v" ]]; then
            echo -e "${RED}ERRO: Símbolo '$search_symbol' não encontrado${NC}"
        else
            echo "ERRO"
        fi
        return 1
    fi
}

# =============================================================================
# FUNÇÃO DE CONFIGURAÇÃO ELETRÔNICA
# =============================================================================

# Buscar configuração eletrônica por símbolo
get_electron_config() {
    local search_symbol="$1"
    local verbose="$2"
    local found=false
    
    while IFS=':' read -r name symbol atomic_num mass radius category config; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        if [[ "$symbol" == "$search_symbol" ]]; then
            if [[ "$verbose" == "-v" ]]; then
                # Modo verbose - mostrar com detalhes
                echo -e "${GREEN}==================================${NC}"
                echo -e "${GREEN}   CONFIGURAÇÃO ELETRÔNICA       ${NC}"
                echo -e "${GREEN}==================================${NC}"
                echo
                echo -e "${BLUE}Elemento:${NC}           ${YELLOW}${name} (${symbol})${NC}"
                echo -e "${BLUE}Número Atômico:${NC}     ${YELLOW}${atomic_num}${NC}"
                echo -e "${BLUE}Config. Eletrônica:${NC} ${CYAN}${config}${NC}"
                echo
                # Análise da configuração
                analyze_electron_config "$config" "$atomic_num"
                echo -e "${PURPLE}==================================${NC}"
            else
                # Modo simples - apenas a configuração
                echo "$config"
            fi
            found=true
            break
        fi
    done < "$DB_FILE"
    
    if [[ "$found" == false ]]; then
        if [[ "$verbose" == "-v" ]]; then
            echo -e "${RED}ERRO: Símbolo '$search_symbol' não encontrado${NC}"
        else
            echo "ERRO"
        fi
        return 1
    fi
}

# =============================================================================
# FUNÇÃO DE RAIO IÔNICO
# =============================================================================

# Buscar raio iônico por símbolo
get_ionic_radius() {
    local search_symbol="$1"
    local verbose="$2"
    local found=false
    
    while IFS=':' read -r name symbol atomic_num mass radius category config; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        if [[ "$symbol" == "$search_symbol" ]]; then
            if [[ "$verbose" == "-v" ]]; then
                # Modo verbose - mostrar com detalhes
                echo -e "${GREEN}==================================${NC}"
                echo -e "${GREEN}        RAIO IÔNICO               ${NC}"
                echo -e "${GREEN}==================================${NC}"
                echo
                echo -e "${BLUE}Elemento:${NC}       ${YELLOW}${name} (${symbol})${NC}"
                echo -e "${BLUE}Número Atômico:${NC} ${YELLOW}${atomic_num}${NC}"
                echo -e "${BLUE}Raio Iônico:${NC}    ${CYAN}${radius} Å${NC}"
                echo
                # Análise do raio
                analyze_ionic_radius "$radius" "$name"
                echo -e "${PURPLE}==================================${NC}"
            else
                # Modo simples - apenas o raio
                echo "$radius"
            fi
            found=true
            break
        fi
    done < "$DB_FILE"
    
    if [[ "$found" == false ]]; then
        if [[ "$verbose" == "-v" ]]; then
            echo -e "${RED}ERRO: Símbolo '$search_symbol' não encontrado${NC}" >&2
        else
            echo "ERRO" >&2
        fi
        return 1
    fi
}

# Analisar raio iônico
analyze_ionic_radius() {
    local radius="$1"
    local name="$2"
    
    echo -e "${BLUE}Análise:${NC}"
    
    # Classificar o tamanho do raio
    if (( $(echo "$radius < 0.5" | bc -l) )); then
        echo -e "  ${YELLOW}Tamanho:${NC} Muito pequeno (< 0.5 Å)"
        echo -e "  ${GREEN}Típico de:${NC} Não metais e ânions pequenos"
    elif (( $(echo "$radius >= 0.5 && $radius < 1.0" | bc -l) )); then
        echo -e "  ${YELLOW}Tamanho:${NC} Pequeno a médio (0.5 - 1.0 Å)"
        echo -e "  ${GREEN}Típico de:${NC} Metais de transição e não metais"
    elif (( $(echo "$radius >= 1.0 && $radius < 1.5" | bc -l) )); then
        echo -e "  ${YELLOW}Tamanho:${NC} Médio a grande (1.0 - 1.5 Å)"
        echo -e "  ${GREEN}Típico de:${NC} Metais alcalinos e alcalino-terrosos"
    else
        echo -e "  ${YELLOW}Tamanho:${NC} Grande (> 1.5 Å)"
        echo -e "  ${GREEN}Típico de:${NC} Metais alcalinos pesados"
    fi
    
    echo -e "  ${YELLOW}Nota:${NC} 1 Å (angstrom) = 10⁻¹⁰ metros"
    echo
}

# Analisar configuração eletrônica
analyze_electron_config() {
    local config="$1"
    local atomic_num="$2"
    
    echo -e "${BLUE}Análise:${NC}"
    
    # Contar elétrons
    local total_electrons=0
    local temp_config="$config"
    
    # Extrair números após cada orbital
    while [[ $temp_config =~ ([0-9]+[spdf][0-9]+) ]]; do
        local orbital="${BASH_REMATCH[1]}"
        local electrons=$(echo "$orbital" | grep -o '[0-9]*$')
        total_electrons=$((total_electrons + electrons))
        temp_config="${temp_config/${BASH_REMATCH[1]}/}"
    done
    
    echo -e "  ${YELLOW}Total de elétrons:${NC} $total_electrons"
    
    # Verificar se é átomo neutro
    if [[ $total_electrons -eq $atomic_num ]]; then
        echo -e "  ${GREEN}Status:${NC} Átomo neutro"
    else
        echo -e "  ${RED}Status:${NC} Íon (diferença: $((atomic_num - total_electrons)))"
    fi
    
    # Identificar camada de valência
    if [[ $config =~ ([0-9]+[spdf][0-9]+)$ ]]; then
        echo -e "  ${YELLOW}Camada de valência:${NC} ${BASH_REMATCH[1]}"
    fi
    echo
}

# =============================================================================
# FUNÇÕES DE EXIBIÇÃO
# =============================================================================

# Exibir informações completas do elemento
display_element_info() {
    local name="$1"
    local symbol="$2"
    local atomic_num="$3"
    local mass="$4"
    local radius="$5"
    local category="$6"
    local config="$7"
    
    echo -e "${GREEN}==================================${NC}"
    echo -e "${GREEN}     INFORMAÇÕES DO ELEMENTO      ${NC}"
    echo -e "${GREEN}==================================${NC}"
    echo
    echo -e "${BLUE}Nome:${NC}                ${YELLOW}${name}${NC}"
    echo -e "${BLUE}Símbolo:${NC}             ${YELLOW}${symbol}${NC}"
    echo -e "${BLUE}Número Atômico:${NC}      ${YELLOW}${atomic_num}${NC}"
    echo -e "${BLUE}Massa Atômica:${NC}       ${YELLOW}${mass} u${NC}"
    echo -e "${BLUE}Raio Iônico:${NC}         ${YELLOW}${radius} Å${NC}"
    echo -e "${BLUE}Categoria:${NC}           ${YELLOW}${category}${NC}"
    echo -e "${BLUE}Config. Eletrônica:${NC}  ${CYAN}${config}${NC}"
    echo
    echo -e "${PURPLE}==================================${NC}"
}

# Listar todos os elementos
list_all() {
    echo -e "${CYAN}===============================================================${NC}"
    echo -e "${CYAN}                    ELEMENTOS DISPONÍVEIS                     ${NC}"
    echo -e "${CYAN}===============================================================${NC}"
    echo
    printf "${YELLOW}%-15s | %-4s | %-4s | %-10s | %-8s${NC}\n" "Nome" "Simb" "Z" "Massa" "Raio(Å)"
    echo "----------------|------|------|------------|----------"
    
    while IFS=':' read -r name symbol atomic_num mass radius category config; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        printf "%-15s | %-4s | %-4s | %-10s | %-8s\n" "$name" "$symbol" "$atomic_num" "$mass" "$radius"
    done < "$DB_FILE"
    echo
}

# =============================================================================
# FUNÇÕES DE LISTAGEM POR FAMÍLIA
# =============================================================================

# Listar todas as famílias disponíveis
list_families() {
    echo -e "${CYAN}================================================================${NC}"
    echo -e "${CYAN}                    FAMÍLIAS QUÍMICAS                          ${NC}"
    echo -e "${CYAN}================================================================${NC}"
    echo
    echo -e "${YELLOW}Famílias disponíveis:${NC}"
    echo
    echo -e "${GREEN}1.${NC}  metal_alcalino           - Metais Alcalinos"
    echo -e "${GREEN}2.${NC}  metal_alcalino_terroso   - Metais Alcalino-Terrosos"
    echo -e "${GREEN}3.${NC}  metal_transicao          - Metais de Transição"
    echo -e "${GREEN}4.${NC}  metal                    - Metais"
    echo -e "${GREEN}5.${NC}  semimetal                - Semimetais (Metaloides)"
    echo -e "${GREEN}6.${NC}  nao_metal                - Não Metais"
    echo -e "${GREEN}7.${NC}  halogenio                - Halogênios"
    echo -e "${GREEN}8.${NC}  gas_nobre                - Gases Nobres"
    echo -e "${GREEN}9.${NC}  lantanideo               - Lantanídeos"
    echo -e "${GREEN}10.${NC} actinideo                - Actinídeos"
    echo
    echo -e "${YELLOW}USO:${NC}"
    echo "  \$0 -f NOME_FAMILIA"
    echo
    echo -e "${YELLOW}EXEMPLOS:${NC}"
    echo "  \$0 -f metal_alcalino"
    echo "  \$0 -f halogenio"
    echo "  \$0 -f gas_nobre"
    echo
}

# Listar elementos por família
list_by_family() {
    local family="$1"
    local count=0
    local elements=()
    local family_name=""
    
    # Mapear nome técnico para nome descritivo
    case "$family" in
        metal_alcalino)
            family_name="Metais Alcalinos (Família 1)"
            ;;
        metal_alcalino_terroso)
            family_name="Metais Alcalino-Terrosos (Família 2)"
            ;;
        metal_transicao)
            family_name="Metais de Transição (Famílias 3-12)"
            ;;
        metal)
            family_name="Metais"
            ;;
        semimetal)
            family_name="Semimetais (Metaloides)"
            ;;
        nao_metal)
            family_name="Não Metais"
            ;;
        halogenio)
            family_name="Halogênios (Família 17)"
            ;;
        gas_nobre)
            family_name="Gases Nobres (Família 18)"
            ;;
        lantanideo)
            family_name="Lantanídeos (Terras Raras)"
            ;;
        actinideo)
            family_name="Actinídeos (Elementos Radioativos)"
            ;;
        *)
            echo -e "${RED}ERRO: Família '$family' não reconhecida${NC}"
            echo -e "${YELLOW}Use: \$0 -f --list para ver as famílias disponíveis${NC}"
            return 1
            ;;
    esac
    
    # Coletar elementos da família
    while IFS=':' read -r name symbol atomic_num mass radius category config; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        if [[ "$category" == "$family" ]]; then
            elements+=("$symbol:$atomic_num:$name")
            ((count++))
        fi
    done < "$DB_FILE"
    
    # Verificar se encontrou elementos
    if [[ $count -eq 0 ]]; then
        echo -e "${YELLOW}AVISO: Nenhum elemento encontrado na família '$family'${NC}"
        return 0
    fi
    
    # Exibir cabeçalho
    echo -e "${CYAN}================================================================${NC}"
    echo -e "${CYAN}                  ${family_name}                                 ${NC}"
    echo -e "${CYAN}================================================================${NC}"
    echo
    echo -e "${GREEN}Total de elementos: $count${NC}"
    echo
    
    # Ordenar elementos por número atômico
    IFS=$'\n' sorted_elements=($(sort -t: -k2 -n <<<"${elements[*]}"))
    unset IFS
    
    # Exibir em formato de tabela
    echo -e "${YELLOW}Símbolo | Z   | Nome${NC}"
    echo "--------|-----|------------------"
    
    for element in "${sorted_elements[@]}"; do
        IFS=':' read -r symbol atomic_num name <<< "$element"
        printf "${YELLOW}%-7s${NC} | ${BLUE}%-3s${NC} | ${PURPLE}%-18s${NC}\n" "$symbol" "$atomic_num" "$name"
    done
    
    echo
    
    # Exibir símbolos em colunas (para fácil visualização)
    echo -e "${CYAN}Símbolos (em ordem de Z):${NC}"
    display_symbols_in_columns "${sorted_elements[@]}"
    echo
}

# Exibir símbolos em colunas formatadas
display_symbols_in_columns() {
    local elements=("$@")
    local symbols=()
    local col_width=4
    local cols_per_line=18
    local col_count=0
    
    # Extrair apenas os símbolos
    for element in "${elements[@]}"; do
        IFS=':' read -r symbol atomic_num name <<< "$element"
        symbols+=("$symbol")
    done
    
    # Exibir em colunas
    echo -n "  "
    for symbol in "${symbols[@]}"; do
        printf "${YELLOW}%-${col_width}s${NC}" "$symbol"
        ((col_count++))
        
        if [[ $col_count -ge $cols_per_line ]]; then
            echo
            echo -n "  "
            col_count=0
        fi
    done
    
    # Nova linha final se necessário
    if [[ $col_count -gt 0 ]]; then
        echo
    fi
}

# =============================================================================
# FUNÇÃO DA TABELA PERIÓDICA VISUAL
# =============================================================================

# Exibir tabela periódica completa
show_periodic_table() {
    # Criar array associativo para elementos por número atômico
    declare -A elements
    
    # Carregar elementos do arquivo
    load_elements_array
    
    # Exibir cabeçalho
    display_table_header
    
    # Exibir cabeçalho das famílias
    display_families_header
    
    # Exibir períodos
    display_period_1
    display_period_2
    display_period_3
    display_period_4
    display_period_5
    display_period_6
    display_period_7
    
    echo
    
    # Exibir lantanídeos e actinídeos
    display_lanthanides
    display_actinides
    
    # Exibir legenda e estatísticas
    display_legend
    display_statistics
}

# =============================================================================
# FUNÇÕES AUXILIARES DA TABELA PERIÓDICA
# =============================================================================

# Carregar elementos em array associativo global
load_elements_array() {
    while IFS=':' read -r name symbol atomic_num mass radius category config; do
        # Pular comentários e linhas vazias
        [[ "$name" =~ ^#.*$ ]] || [[ -z "$name" ]] && continue
        
        elements[$atomic_num]="$symbol"
    done < "$DB_FILE"
}

# Exibir cabeçalho da tabela
display_table_header() {
    echo -e "${CYAN}================================================================${NC}"
    echo -e "${CYAN}                        TABELA PERIÓDICA                       ${NC}"
    echo -e "${CYAN}================================================================${NC}"
    echo
}

# Exibir cabeçalho das famílias
display_families_header() {
    echo -e "${PURPLE}Famílias:${NC}"
    printf " "
    for family in {1..18}; do 
        printf "${PURPLE}%2d${NC}  " $family
    done
    echo
    echo
}

# Formatar célula (linha do símbolo)
format_symbol_line() {
    local z="$1"
    local symbol="${elements[$z]:-"  "}"
    
    if [[ -n "${elements[$z]}" ]]; then
        printf "${YELLOW}%2s${NC}  " "$symbol"
    else
        printf "    "
    fi
}

# Formatar célula (linha do número)
format_number_line() {
    local z="$1"
    
    if [[ -n "${elements[$z]}" ]]; then
        printf "${BLUE}%2d${NC}  " "$z"
    else
        printf "    "
    fi
}

# Exibir período 1
display_period_1() {
    echo -n "  "
    format_symbol_line 1
    printf "%*s" 62 ""  # Espaços para alinhar He
    format_symbol_line 2
    echo
    echo -n "  "
    format_number_line 1
    printf "%*s" 62 ""  # Espaços para alinhar He
    format_number_line 2
    echo
    echo
}

# Exibir período 2
display_period_2() {
    echo -n "  "
    for z in 3 4; do format_symbol_line $z; done
    printf "%*s" 39 ""  # Espaços para o meio
    for z in 5 6 7 8 9 10; do format_symbol_line $z; done
    echo
    echo -n "  "
    for z in 3 4; do format_number_line $z; done
    printf "%*s" 39 ""  # Espaços para o meio
    for z in 5 6 7 8 9 10; do format_number_line $z; done
    echo
    echo
}

# Exibir período 3
display_period_3() {
    echo -n "  "
    for z in 11 12; do format_symbol_line $z; done
    printf "%*s" 39 ""  # Espaços para o meio
    for z in 13 14 15 16 17 18; do format_symbol_line $z; done
    echo
    echo -n "  "
    for z in 11 12; do format_number_line $z; done
    printf "%*s" 39 ""  # Espaços para o meio
    for z in 13 14 15 16 17 18; do format_number_line $z; done
    echo
    echo
}

# Exibir período 4
display_period_4() {
    echo -n "  "
    for z in {19..36}; do format_symbol_line $z; done
    echo
    echo -n "  "
    for z in {19..36}; do format_number_line $z; done
    echo
    echo
}

# Exibir período 5
display_period_5() {
    echo -n "  "
    for z in {37..54}; do format_symbol_line $z; done
    echo
    echo -n "  "
    for z in {37..54}; do format_number_line $z; done
    echo
    echo
}

# Exibir período 6
display_period_6() {
    echo -n "  "
    for z in 55 56; do format_symbol_line $z; done
    printf "${PURPLE}**${NC}  "  # Lantanídeos
    for z in {72..86}; do format_symbol_line $z; done
    echo
    echo -n "  "
    for z in 55 56; do format_number_line $z; done
    printf "${PURPLE}**${NC}  "  # Números dos lantanídeos
    for z in {72..86}; do format_number_line $z; done
    echo
    echo
}

# Exibir período 7
display_period_7() {
    echo -n "  "
    for z in 87 88; do format_symbol_line $z; done
    printf "${PURPLE}**${NC}  "  # Actinídeos
    for z in {104..118}; do format_symbol_line $z; done
    echo
    echo -n "  "
    for z in 87 88; do format_number_line $z; done
    printf "${PURPLE}**${NC}  "  # Números dos actinídeos
    for z in {104..118}; do format_number_line $z; done
    echo
    echo
}

# Exibir lantanídeos
display_lanthanides() {
    echo -e "${PURPLE}Lantanídeos (Família 3):${NC}"
    echo -n "  "
    for z in {57..71}; do format_symbol_line $z; done
    echo
    echo -n "  "
    for z in {57..71}; do format_number_line $z; done
    echo
    echo
}

# Exibir actinídeos
display_actinides() {
    echo -e "${PURPLE}Actinídeos (Família 3):${NC}"
    echo -n "  "
    for z in {89..103}; do format_symbol_line $z; done
    echo
    echo -n "  "
    for z in {89..103}; do format_number_line $z; done
    echo
    echo
}

# Exibir legenda
display_legend() {
    echo -e "${CYAN}Legenda:${NC}"
    echo -e "${PURPLE}Números roxos${NC} - Famílias (grupos) da tabela periódica"
    echo -e "${PURPLE}**${NC} - Lantanídeos/Actinídeos (família 3)"
    echo -e "${YELLOW}H${NC}  - Símbolo (amarelo)"
    echo -e "${BLUE}1${NC}  - Número atômico (azul)"
    echo
}

# Exibir estatísticas
display_statistics() {
    local total_elements=${#elements[@]}
    echo -e "${GREEN}Total de elementos no banco: $total_elements${NC}"
}

# =============================================================================
# FUNÇÃO DE AJUDA
# =============================================================================

# Exibir ajuda
show_help() {
    echo -e "${CYAN}==================================${NC}"
    echo -e "${CYAN}      TABELA PERIÓDICA CLI        ${NC}"
    echo -e "${CYAN}==================================${NC}"
    echo
    echo -e "${YELLOW}USO:${NC} \$0 [OPÇÃO] [ELEMENTO] [SUB-OPÇÃO]"
    echo
    echo -e "${YELLOW}OPÇÕES:${NC}"
    echo "  -n NOME     Buscar por nome do elemento"
    echo "  -s SÍMBOLO  Buscar por símbolo químico (retorna massa)"
    echo "  -c SÍMBOLO  Configuração eletrônica"
    echo "  -r SÍMBOLO  Raio iônico"
    echo "  -f FAMÍLIA  Listar elementos por família química"
    echo "  -l          Listar todos os elementos"
    echo "  -t          Exibir tabela periódica visual"
    echo "  -h          Mostrar esta ajuda"
    echo
    echo -e "${YELLOW}SUB-OPÇÕES:${NC}"
    echo "  -v          Modo verbose (informações detalhadas)"
    echo "  -s, --simple  Modo simples (apenas símbolos, com -f)"
    echo "  --list      Listar famílias disponíveis (com -f)"
    echo
    echo -e "${YELLOW}EXEMPLOS:${NC}"
    echo "  \$0 -n hidrogênio"
    echo "  \$0 -s H -v          # Informações completas do hidrogênio"
    echo "  \$0 -s H             # Apenas massa atômica: 1.008"
    echo "  \$0 -r O             # Apenas raio iônico: 0.48"
    echo "  \$0 -r O -v          # Raio iônico detalhado do oxigênio"
    echo "  \$0 -c O -v          # Config. eletrônica detalhada do oxigênio"
    echo "  \$0 -c O             # Apenas config.: [He] 2s2 2p4"
    echo "  \$0 -f --list        # Listar todas as famílias"
    echo "  \$0 -f metal_alcalino      # Elementos alcalinos (completo)"
    echo "  \$0 -f halogenio -s        # Apenas símbolos dos halogênios"
    echo "  \$0 -l"
    echo "  \$0 -t"
    echo
    echo -e "${CYAN}NOTAS:${NC}"
    echo "  • O modo simples é útil para scripts que precisam apenas do valor"
    echo "  • Use -s para massa atômica, -r para raio iônico, -c para config. eletrônica"
    echo "  • Use -f FAMÍLIA -s para listar apenas símbolos"
    echo
}
