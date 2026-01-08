package com.elt;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;

import java.sql.Connection;
import java.sql.SQLException;

public class DatabaseManager {

    private static HikariDataSource dataSource;

    // Use Env Vars if available (Docker), else localhost default
    private static final String JDBC_URL = System.getenv("DB_URL") != null ? System.getenv("DB_URL") : "jdbc:oracle:thin:@//localhost:1521/XEPDB1";
    private static final String USERNAME = System.getenv("DB_USER") != null ? System.getenv("DB_USER") : "system";
    private static final String PASSWORD = System.getenv("DB_PASSWORD") != null ? System.getenv("DB_PASSWORD") : "password";

    static {
        HikariConfig config = new HikariConfig();
        config.setJdbcUrl(JDBC_URL);
        config.setUsername(USERNAME);
        config.setPassword(PASSWORD);
        
        // Optimizations for high throughput
        config.setMaximumPoolSize(20); // Adjust based on DB capacity
        config.setMinimumIdle(5);
        config.setAutoCommit(false); // We want batching
        config.addDataSourceProperty("cachePrepStmts", "true");
        config.addDataSourceProperty("prepStmtCacheSize", "250");
        config.addDataSourceProperty("prepStmtCacheSqlLimit", "2048");

        dataSource = new HikariDataSource(config);
    }

    public static Connection getConnection() throws SQLException {
        return dataSource.getConnection();
    }

    public static void close() {
        if (dataSource != null) {
            dataSource.close();
        }
    }
}
