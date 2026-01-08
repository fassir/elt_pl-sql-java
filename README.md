# Sistema Integrado de Processamento de Dados (ELT High-Performance)

## 📌 O que este projeto faz?
Imagine este sistema como uma **Fábrica Inteligente de Informação**.

1.  **A Coleta (Java)**: O sistema vai na internet (API pública) e busca milhares de dados de pessoas (fictícias).
2.  **O Armazém (Oracle)**: Ele joga todos esses dados brutos dentro de um banco de dados superpotente.
3.  **O Cérebro (PL/SQL)**: Aqui é onde a mágica acontece. O Banco de Dados **pensa sozinho**. Ele organiza, corrige erros e classifica as pessoas sem ajuda humana.
4.  **O Painel (Grafana)**: Mostra gráficos ao vivo de tudo o que está acontecendo (Lucro previsto, Qualidade de vida, Velocidade).

---

## 🧠 A "Mágica" do Banco de Dados (PL/SQL)

O grande diferencial deste projeto é que não usamos o Java para fazer contas difíceis. Deixamos o Banco de Dados (Oracle) fazer o trabalho pesado. Veja o que ele faz automaticamente:
![alt text](images/image3.png)
### 1. Separa o "Joio do Trigo" (Qualidade de Dados)
Assim que os dados chegam, o sistema verifica:
*   ❌ A pessoa tem 200 anos? (Idade Inválida)
*   ❌ O e-mail está quebrado?
*   ✅ Se passar, entra. Se falhar, vai para uma tabela de "Lixo" (`rejected_rows`) para análise posterior.

### 2. Classificação Automática (Segmentação)
O sistema lê o perfil de cada pessoa e coloca um "Rótulo" (Tier) nela instantaneamente:
*   💎 **VIP**: Jovens acima de 18 anos dos EUA ou França.
*   🥇 **GOLD**: Pessoas acima de 40 anos (de qualquer lugar).
*   👤 **STANDARD**: O restante.

### 3. Inteligência de Negócio (KPIs) e Monitoramento
*   💰 **Receita Projetada (LTV)**: Uma fórmula que estima quanto dinheiro aquele cliente pode trazer.
*   🚨 **Alarme de Problemas**: O **Prometheus** vigia tudo. Se o banco ficar lento ou der erro, ele dispara um alerta.
*   🖥️ **Infraestrutura**: Monitoramos quanto de **CPU** e **Disco** a aplicação está gastando em tempo real.

---

## 🚀 Como Rodar o Projeto (Passo a Passo)

Você só precisa de um comando. O sistema usa "Containers", que são como caixas virtuais que já vêm com tudo instalado.

### 1. Iniciar o Sistema
Abra seu terminal na pasta do projeto e digite:

```bash
docker compose up --build
```

Isso vai baixar o Banco de Dados, o Painel Gráfico e o nosso Programa, e ligar todos eles.

### 2. Acessar o Painel de Controle (Grafana)
Abra seu navegador e vá em: **[http://localhost:3000](http://localhost:3000)**
*   **Usuário**: `admin`
*   **Senha**: `admin`

Lá você verá gráficos coloridos de:
*   Velocidade de processamento.
*   Total de dinheiro (LTV) processado.
*   Média de idade e países das pessoas.

### 3. Fazer a Mágica Acontecer (Ingestão)
O sistema fica "parado" esperando seu comando. Para começar a processar dados:

1.  Abra outro terminal.
2.  Conecte-se ao sistema com este comando:
    ```bash
    docker attach elt-app
    ```
3.  Vai aparecer um menu. Digite **`1`** e aperte **Enter**.
![alt text](images/image1.png)
4.  **Olhe para o Grafana!** Os gráficos vão começar a subir na hora.

---

## 🛠️ Detalhes Técnicos (Para Curiosos)

Para quem entende de programação, aqui está o que está rodando "debaixo do capô":

| Componente | Tecnologia | Função | Funciomanento |
| :--- | :--- | :--- | :--- |
| **Ingestão** | Java 21 | Coletor | Usa **Virtual Threads** (tecnologia nova do Java) para baixar milhares de arquivos sem travar. |
| **Banco** | Oracle XE | Processador | Usa **PL/SQL** (código que roda dentro do banco) para ser 100x mais rápido que o Java. |
| **Segurança** | Resilience4j | Proteção | Se a internet cair, o sistema "desarma" (Circuit Breaker) para não quebrar. |
| **Dashboards** | Grafana | Visão | Conecta no banco e mostra os números transformados. |

---

### ❓ Dúvidas Comuns

**"O gráfico está vazio!"**
![alt text](images/image2.png)
R: Você precisa rodar o passo 3 ("Fazer a Mágica Acontecer"). Se não mandar processar, não tem dados.

**"Deu erro no começo, mas depois funcionou."**
R: Normal. O banco de dados demora um pouco para "acordar" na primeira vez. O sistema tenta reconectar sozinho.
