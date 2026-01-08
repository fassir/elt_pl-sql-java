package com.elt;

import java.io.StringReader;
import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;

import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.DistributionSummary;
import io.micrometer.core.instrument.Timer;
import io.micrometer.prometheus.PrometheusConfig;
import io.micrometer.prometheus.PrometheusMeterRegistry;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import io.micrometer.core.instrument.binder.system.ProcessorMetrics;
import io.micrometer.core.instrument.binder.system.DiskSpaceMetrics;
import io.micrometer.core.instrument.binder.jvm.JvmMemoryMetrics;
import java.io.File;

public class IngestionService {

    // Shared registry to be accessed by App.java server
    public static final PrometheusMeterRegistry registry = new PrometheusMeterRegistry(PrometheusConfig.DEFAULT);

    private final ApiClient apiClient;
    private final ExecutorService executor;
    private final ObjectMapper objectMapper;

    private final Counter successCounter;
    private final Counter errorCounter;
    private final Timer apiTimer;
    private final Timer dbInsertTimer;
    private final DistributionSummary ageDistribution;

    public IngestionService() {
        this.apiClient = new ApiClient();
        this.executor = Executors.newVirtualThreadPerTaskExecutor();
        this.objectMapper = new ObjectMapper();

        // Bind System Metrics
        new ProcessorMetrics().bindTo(registry);
        new DiskSpaceMetrics(new File(".")).bindTo(registry);
        new JvmMemoryMetrics().bindTo(registry);

        // Use the static registry
        this.successCounter = registry.counter("elt.ingestion.success");
        this.errorCounter = registry.counter("elt.ingestion.errors");
        this.apiTimer = registry.timer("elt.api.latency");
        this.dbInsertTimer = registry.timer("elt.db.insert.latency");
        this.ageDistribution = DistributionSummary.builder("elt.user.age")
                .description("Distribution of user ages")
                .register(registry);
    }

    public void startIngestion(int totalBatches) {
        System.out.println(
                "Iniciando ingestão de " + totalBatches + " lotes (aprox. " + (totalBatches * 500) + " usuários)...");

        for (int i = 0; i < totalBatches; i++) {
            executor.submit(this::ingestBatch);
        }
    }

    private void ingestBatch() {
        try {
            // 1. Extract
            String json;
            long startApi = System.nanoTime();
            try {
                json = apiClient.fetchData();
            } finally {
                apiTimer.record(System.nanoTime() - startApi, TimeUnit.NANOSECONDS);
            }

            // 2. Load (to Staging)
            long startDb = System.nanoTime();
            try (Connection conn = DatabaseManager.getConnection();
                    PreparedStatement ps = conn.prepareStatement("INSERT INTO stg_users_raw (raw_json) VALUES (?)")) {

                // Using setCharacterStream or setString for CLOB is often easier/faster
                // depending on driver
                ps.setCharacterStream(1, new StringReader(json));
                ps.executeUpdate();
                conn.commit();

                successCounter.increment();
            } finally {
                dbInsertTimer.record(System.nanoTime() - startDb, TimeUnit.NANOSECONDS);
            }

            // 3. Business Metrics Extraction (Async/Parallel to not block IO too much, but
            // here inline for simplicity)
            try {
                JsonNode root = objectMapper.readTree(json);
                JsonNode results = root.get("results");
                if (results != null && results.isArray()) {
                    for (JsonNode user : results) {
                        String country = user.path("location").path("country").asText("Unknown");
                        int age = user.path("dob").path("age").asInt(0);

                        // --- BUSINESS LOGIC ENRICHMENT (KPIs) ---
                        // 1. Enrich with mock HDI (Human Development Index)
                        double hdi = 0.70; // Default
                        if (country.equalsIgnoreCase("Brazil"))
                            hdi = 0.76;
                        else if (country.equalsIgnoreCase("United States"))
                            hdi = 0.92;
                        else if (country.equalsIgnoreCase("France"))
                            hdi = 0.90;

                        // 2. Calculate Projected LTV (Lifetime Value) based on Age & HDI
                        // Younger people in higher HDI countries might have higher LTV for this fake
                        // product
                        double revenue = (100 - age) * (hdi * 100);

                        // 3. Expose Business Metrics
                        registry.counter("elt.user.country", "country", country).increment();
                        registry.summary("elt.business.hdi", "country", country).record(hdi);
                        registry.summary("elt.business.revenue", "country", country).record(revenue);

                        // Age distribution with country tag
                        DistributionSummary.builder("elt.user.age")
                                .description("Distribution of user ages")
                                .tag("country", country)
                                .register(registry)
                                .record(age);
                    }
                }
            } catch (Exception e) {
                System.err.println("Falha ao processar métricas: " + e.getMessage());
            }

        } catch (Exception e) {
            errorCounter.increment();
            System.err.println("Erro na tarefa de ingestão: " + e.getMessage());
        }
    }

    public void triggerEtlProcess() {
        System.out.println("Disparando transformação PL/SQL...");
        try (Connection conn = DatabaseManager.getConnection();
                CallableStatement cs = conn.prepareCall("{call elt_pkg.process_staging_data(?)}")) {

            cs.setInt(1, 10000); // Process 10k rows at a time
            cs.execute();
            conn.commit();
            System.out.println("Processo ETL Disparado com Sucesso.");

        } catch (Exception e) {
            System.err.println("Falha no Processo ETL: " + e.getMessage());
        }
    }

    public void printStats() {
        System.out.printf("Estatísticas: Lotes Sucesso=%.0f, Erros=%.0f%n", successCounter.count(),
                errorCounter.count());
        System.out.printf("Latência (Média): API=%.2f ms, BD=%.2f ms%n",
                apiTimer.mean(TimeUnit.MILLISECONDS),
                dbInsertTimer.mean(TimeUnit.MILLISECONDS));
    }
}
