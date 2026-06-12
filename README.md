<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:1F9BD4,50:2E75B6,100:16265F&height=200&section=header&text=ELT%20PL%2FSQL%20%2B%20Java&fontSize=52&fontColor=ffffff&fontAlignY=38&desc=Pipeline%20ELT%20de%20Alta%20Performance%20com%20Observabilidade%20em%20Tempo%20Real&descAlignY=58&descSize=18&animation=fadeIn" />

<br/>

![Java](https://img.shields.io/badge/Java-21%20Virtual%20Threads-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white)
![Oracle](https://img.shields.io/badge/Oracle%20XE-PL%2FSQL-F80000?style=for-the-badge&logo=oracle&logoColor=white)
![Docker](https://img.shields.io/badge/Docker%20Compose-Infra-2496ED?style=for-the-badge&logo=docker&logoColor=white)

[![Grafana](https://img.shields.io/badge/Grafana-Dashboards-F46800?style=flat-square&logo=grafana&logoColor=white)]()
[![Prometheus](https://img.shields.io/badge/Prometheus-Alertas-E6522C?style=flat-square&logo=prometheus&logoColor=white)]()
[![Status](https://img.shields.io/badge/Status-Ativo-brightgreen?style=flat-square)]()
[![Author](https://img.shields.io/badge/Autor-Fabio%20Piassi-0A66C2?style=flat-square&logo=linkedin)](https://linkedin.com/in/fabio-piassi)

</div>

---

## 📊 Sobre o Projeto

**ELT PL/SQL + Java** é um pipeline de **extração, carregamento e transformação** (ELT) de alta performance que demonstra a integração moderna entre Java 21 com Virtual Threads, banco Oracle XE com PL/SQL e observabilidade completa via Grafana + Prometheus.

> Pipeline ELT enterprise-grade: coleta, processa, segmenta e monitora — com infraestrutura 100% containerizada.

### 🎯 Diferenciais Técnicos

- **Java 21 Virtual Threads** — concorrência de alto throughput sem overhead de threads nativas
- **PL/SQL avançado** — validação, segmentação e cálculo de LTV diretamente no banco
- **Observabilidade completa** — métricas de CPU, disco, erros e latência em tempo real
- **Infraestrutura como código** — toda a stack sobe com um único `docker compose up`

---

## 🏗️ Arquitetura ELT

```
                    ┌─────────────────────────────────────────────┐
                    │              API PÚBLICA                     │
                    │         (Fonte de Dados Externa)             │
                    └──────────────────┬──────────────────────────┘
                                       │  HTTP/REST
                    ┌──────────────────▼──────────────────────────┐
                    │           Java 21 — ApiClient.java           │
                    │        Virtual Threads (Loom)                │
                    │   • Coleta paralela de dados                 │
                    │   • Retry automático com backoff             │
                    └──────────────────┬──────────────────────────┘
                                       │  JDBC (Oracle Driver)
                    ┌──────────────────▼──────────────────────────┐
                    │        DatabaseManager.java                  │
                    │   • Pool de conexões                         │
                    │   • Batch inserts otimizados                 │
                    └──────────────────┬──────────────────────────┘
                                       │
          ┌────────────────────────────▼────────────────────────────┐
          │                  Oracle XE — PL/SQL                      │
          │   ┌─────────────┐  ┌──────────────┐  ┌──────────────┐  │
          │   │ Validação   │  │ Segmentação  │  │  Cálculo LTV │  │
          │   │ de Dados    │  │ VIP/Gold/Std │  │  por Cliente │  │
          │   └─────────────┘  └──────────────┘  └──────────────┘  │
          └────────────────────────────┬────────────────────────────┘
                                       │
          ┌────────────────────────────▼────────────────────────────┐
          │              Observabilidade                              │
          │   ┌──────────────────┐      ┌───────────────────────┐   │
          │   │   Prometheus     │      │       Grafana          │   │
          │   │ • Métricas CPU   │─────►│ • Dashboards em real  │   │
          │   │ • Métricas disco │      │   time                 │   │
          │   │ • Alertas        │      │ • Visualização ELT     │   │
          │   └──────────────────┘      └───────────────────────┘   │
          └─────────────────────────────────────────────────────────┘
```

---

## 📁 Estrutura do Projeto

```
elt_pl-sql-java/
├── src/main/java/com/elt/
│   ├── ApiClient.java          # Coleta de dados da API pública
│   ├── App.java                # Menu interativo + orquestração
│   ├── DatabaseManager.java    # Gerenciamento de conexões Oracle
│   └── IngestionService.java   # Serviço principal de ingestão ELT
├── sql/
│   ├── init_tables.sql         # Criação de tabelas Oracle
│   └── analyze_data.sql        # Procedures PL/SQL de análise
├── grafana/
│   └── provisioning/           # Dashboards e datasources auto-provisionados
├── docker-compose.yml          # Stack completa containerizada
└── prometheus.yml              # Configuração de métricas e alertas
```

---

<div align="center">

## 🛠️ Stack Tecnológico

[![skillicons](https://skillicons.dev/icons?i=java,docker,grafana,prometheus&theme=dark)](https://skillicons.dev)

</div>

<details>
<summary>📦 Componentes e Versões</summary>

| Componente | Versão | Papel no Pipeline |
|---|---|---|
| Java | 21 (LTS) | Orquestração ELT + Virtual Threads |
| Oracle XE | 21c | Armazenamento + PL/SQL |
| Docker Compose | 3.8+ | Infraestrutura containerizada |
| Grafana | 10.x | Dashboards de observabilidade |
| Prometheus | 2.x | Coleta e alertas de métricas |
| Maven | 3.9+ | Build e dependências Java |

</details>

---

## ⚙️ Configuração e Execução

### Pré-requisitos

- Docker Engine 24+ e Docker Compose
- Java 21+ (JDK) para desenvolvimento local
- Maven 3.9+

### Subindo a Infraestrutura Completa

```bash
# 1. Clone o repositório
git clone https://github.com/fassir/elt_pl-sql-java.git
cd elt_pl-sql-java

# 2. Suba toda a stack com Docker Compose
docker compose up -d

# Serviços iniciados:
#  • Oracle XE    → localhost:1521
#  • Grafana      → localhost:3000  (admin/admin)
#  • Prometheus   → localhost:9090

# 3. Aguarde Oracle inicializar (~2 min) e rode o pipeline
./mvnw clean package -q
java -jar target/elt-pipeline.jar
```

### Menu Interativo

```
╔══════════════════════════════════╗
║    ELT Pipeline — Menu           ║
╠══════════════════════════════════╣
║  [1] Ingestão completa           ║
║  [2] Apenas extração (API)       ║
║  [3] Apenas transformação (SQL)  ║
║  [4] Relatório de segmentação    ║
║  [5] Status das métricas         ║
║  [0] Sair                        ║
╚══════════════════════════════════╝
```

---

## 🗄️ Lógica PL/SQL — Segmentação de Clientes

<details>
<summary>📋 Procedure de Segmentação VIP/Gold/Standard</summary>

```sql
-- Segmentação baseada em LTV calculado
CREATE OR REPLACE PROCEDURE segmentar_clientes AS
BEGIN
    -- Calcula LTV e aplica segmentação
    UPDATE clientes c
    SET c.segmento = CASE
        WHEN c.ltv_calculado >= 10000 THEN 'VIP'
        WHEN c.ltv_calculado >= 5000  THEN 'Gold'
        ELSE 'Standard'
    END,
    c.data_segmentacao = SYSDATE;

    -- Validação de consistência
    DELETE FROM staging_invalidos
    WHERE status_validacao = 'ERRO';

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Segmentação concluída: ' || SQL%ROWCOUNT || ' clientes.');
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END segmentar_clientes;
/
```

</details>

---

## 📈 Observabilidade com Grafana + Prometheus

<details>
<summary>🔍 Métricas Monitoradas</summary>

| Métrica | Tipo | Descrição |
|---|---|---|
| `elt_records_ingested_total` | Counter | Total de registros ingeridos |
| `elt_processing_duration_seconds` | Histogram | Latência de processamento |
| `elt_errors_total` | Counter | Erros por etapa do pipeline |
| `system_cpu_usage` | Gauge | Uso de CPU do host |
| `system_disk_free_bytes` | Gauge | Espaço livre em disco |
| `oracle_sessions_active` | Gauge | Sessões Oracle ativas |

</details>

**Acesse o Grafana em** `http://localhost:3000` — dashboards são auto-provisionados.

---

## ⚡ Java 21 Virtual Threads

```java
// Ingestão paralela com Virtual Threads (Project Loom)
try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
    List<Future<Integer>> futures = endpoints.stream()
        .map(endpoint -> executor.submit(() ->
            apiClient.fetchAndLoad(endpoint)))
        .toList();

    int total = futures.stream()
        .mapToInt(f -> f.get())
        .sum();

    log.info("Total ingerido: {} registros", total);
}
```

> Virtual Threads eliminam o overhead de threads OS, permitindo milhares de conexões concorrentes com footprint mínimo.

---

<details>
<summary>🚀 Monitoramento de Alertas Prometheus</summary>

```yaml
# prometheus.yml — Regras de alerta
groups:
  - name: elt_alerts
    rules:
      - alert: ELTHighErrorRate
        expr: rate(elt_errors_total[5m]) > 0.1
        for: 2m
        labels:
          severity: warning
        annotations:
          summary: "Taxa de erros ELT elevada"

      - alert: OracleLowDiskSpace
        expr: system_disk_free_bytes < 1073741824
        labels:
          severity: critical
```

</details>

---

<div align="center">

## 👤 Autor

**Fabio Piassi**

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Fabio%20Piassi-0A66C2?style=for-the-badge&logo=linkedin)](https://linkedin.com/in/fabio-piassi)
[![GitHub](https://img.shields.io/badge/GitHub-fassir-181717?style=for-the-badge&logo=github)](https://github.com/fassir)

*Engenheiro de Dados | Java | Oracle | Infraestrutura Cloud-Native*

</div>

---

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:16265F,50:2E75B6,100:1F9BD4&height=120&section=footer" />
