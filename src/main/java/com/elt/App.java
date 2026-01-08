package com.elt;

import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.ScheduledFuture;
import java.util.concurrent.TimeUnit;
import java.util.Scanner;
import com.sun.net.httpserver.HttpServer;
import java.io.OutputStream;
import java.net.InetSocketAddress;

public class App {
    public static void main(String[] args) throws Exception { // Exception for HttpServer
        System.out.println("=== High Volume Java ELT (Virtual Threads + PL/SQL) ===");

        // Start Metrics Server
        HttpServer server = HttpServer.create(new InetSocketAddress(8080), 0);
        server.createContext("/metrics", httpExchange -> {
            String response = IngestionService.registry.scrape();
            httpExchange.getResponseHeaders().set("Content-Type", "text/plain; version=0.0.4; charset=utf-8");
            httpExchange.sendResponseHeaders(200, response.getBytes().length);
            try (OutputStream os = httpExchange.getResponseBody()) {
                os.write(response.getBytes());
            }
        });
        new Thread(server::start).start();
        System.out.println(">>> Metrics Server started at http://localhost:8080/metrics");

        IngestionService service = new IngestionService();
        Scanner scanner = new Scanner(System.in);
        ScheduledExecutorService scheduler = Executors.newSingleThreadScheduledExecutor();
        ScheduledFuture<?> scheduledTask = null;
        boolean running = true;

        while (running) {
            System.out.println("\n--- MENU DE CONTROLE ELT ---");
            System.out.println("1. Disparar Carga (5.000 usuários)");
            System.out.println("2. Iniciar Auto-Ingestão (Contínuo)");
            System.out.println("3. Disparar Processamento PL/SQL (Manual)");
            System.out.println("4. Mostrar Estatísticas");
            System.out.println("5. Sair");
            System.out.print("Escolha uma opção: ");

            String input = scanner.nextLine();

            switch (input) {
                case "1":
                    service.startIngestion(10); // 10 batches = 5000 users
                    break;
                case "2":
                    if (scheduledTask == null || scheduledTask.isCancelled()) {
                        System.out.println(">>> Auto-Ingestão ATIVADA. Executando a cada 30 segundos...");
                        scheduledTask = scheduler.scheduleWithFixedDelay(() -> {
                            System.out.println("\n[Auto-Run] Iniciando Ciclo...");
                            service.startIngestion(5); // Ingest 2500 users

                            // Simple wait to allow ingestion to likely finish before ELT
                            // In prod, use CompletableFuture or robust state checks
                            try {
                                Thread.sleep(5000);
                            } catch (InterruptedException e) {
                            }

                            service.triggerEtlProcess();
                            System.out.println("[Auto-Run] Ciclo Completo.\n");
                        }, 0, 30, TimeUnit.SECONDS);
                    } else {
                        System.out.println(">>> Auto-Ingestão DESATIVADA.");
                        scheduledTask.cancel(false);
                    }
                    break;
                case "3":
                    service.triggerEtlProcess();
                    break;
                case "4":
                    service.printStats();
                    break;
                case "5":
                    running = false;
                    break;
                default:
                    System.out.println("Opção inválida.");
            }

            // Give a little time for async logs to print cleanly
            try {
                Thread.sleep(500);
            } catch (InterruptedException e) {
            }
        }

        System.out.println("Desligando o sistema...");
        if (scheduledTask != null)
            scheduledTask.cancel(true);
        scheduler.shutdown();
        scanner.close();
        DatabaseManager.close();
        System.exit(0);
    }
}
