# blockchain/oracles/

Reservado para serviços de oráculo: processos que levam dados de fora para a chain (por exemplo, cotação ou
confirmação externa), cada um como projeto autocontido nesta pasta.

Nenhum oráculo foi desenhado ainda. Antes de criar um, ele passa pelo mesmo caminho do resto do sistema: decisão
numerada e ADR, threat model (fonte de dado, assinatura, frescor, manipulação) e LLD da função on-chain que o
consome. No desenho atual, o que vem de fora chega por assinatura de quem é a fonte (prova de conciliação do banco,
D114) e não por oráculo genérico.
