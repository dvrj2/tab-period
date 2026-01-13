 TABELA PERIÓDICA CLI 
==

Aplicativo em Bash que lista a tabela períodica, a família ou o elemento químico junto com outras informações químicas relevantes.
Uso do aplicativo é descrito logo abaixo.

USO: $0 [OPÇÃO] [ELEMENTO] [SUB-OPÇÃO]

OPÇÕES:
  -n NOME     Buscar por nome do elemento
  
  -s SÍMBOLO  Buscar por símbolo químico (retorna massa)
  
  -c SÍMBOLO  Configuração eletrônica
  
  -r SÍMBOLO  Raio iônico
  
  -f FAMÍLIA  Listar elementos por família química
  
  -l          Listar todos os elementos
  
  -t          Exibir tabela periódica visual
  
  -h          Mostrar esta ajuda

SUB-OPÇÕES:

  -v          Modo verbose (informações detalhadas)
  
  -s, --simple  Modo simples (apenas símbolos, com -f)
  
  --list      Listar famílias disponíveis (com -f)

EXEMPLOS:

  $0 -n hidrogênio
  
  $0 -s H -v          # Informações completas do hidrogênio
  
  $0 -s H             # Apenas massa atômica: 1.008
  
  $0 -r O             # Apenas raio iônico: 0.48
  
  $0 -r O -v          # Raio iônico detalhado do oxigênio
  
  $0 -c O -v          # Config. eletrônica detalhada do oxigênio
  
  $0 -c O             # Apenas config.: [He] 2s2 2p4
  
  $0 -f --list        # Listar todas as famílias
  
  $0 -f metal_alcalino      # Elementos alcalinos (completo)
  
  $0 -f halogenio -s        # Apenas símbolos dos halogênios
  
  $0 -l
  
  $0 -t

NOTAS:

  • O modo simples é útil para scripts que precisam apenas do valor
  
  • Use -s para massa atômica, -r para raio iônico, -c para config. eletrônica
  
  • Use -f FAMÍLIA -s para listar apenas símbolos

