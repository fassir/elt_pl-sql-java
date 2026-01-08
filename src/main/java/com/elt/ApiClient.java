package com.elt;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.function.Supplier;

import io.github.resilience4j.circuitbreaker.CircuitBreaker;
import io.github.resilience4j.circuitbreaker.CircuitBreakerConfig;
import io.github.resilience4j.circuitbreaker.CircuitBreakerRegistry;

public class ApiClient {

    private final HttpClient httpClient;
    private final String API_URL = "https://randomuser.me/api/?results=500&nat=us,br,fr"; // Chunk of 500
    private final CircuitBreaker circuitBreaker;

    public ApiClient() {
        // Use Virtual Threads for the executor if needed, though HttpClient is async by default
        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(10))
                .executor(Executors.newVirtualThreadPerTaskExecutor())
                .build();

        // Circuit Breaker Config
        CircuitBreakerConfig config = CircuitBreakerConfig.custom()
                .failureRateThreshold(50) // Open if 50% requests fail
                .waitDurationInOpenState(Duration.ofSeconds(10)) // Wait 10s before trying again
                .slidingWindowSize(10) // Check last 10 calls
                .build();
        
        CircuitBreakerRegistry registry = CircuitBreakerRegistry.of(config);
        this.circuitBreaker = registry.circuitBreaker("apiClient");
    }

    public String fetchData() throws Exception {
        Supplier<String> decoratedSupplier = CircuitBreaker.decorateSupplier(circuitBreaker, () -> {
            try {
                HttpRequest request = HttpRequest.newBuilder()
                        .uri(URI.create(API_URL))
                        .GET()
                        .timeout(Duration.ofSeconds(20))
                        .header("Accept", "application/json")
                        .build();

                HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());

                if (response.statusCode() != 200) {
                    throw new RuntimeException("API Call failed: " + response.statusCode());
                }

                return response.body();
            } catch (Exception e) {
                throw new RuntimeException(e);
            }
        });

        return decoratedSupplier.get();
    }
}
