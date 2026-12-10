package dev.devopslab.taskapi.chaos;

import org.springframework.stereotype.Component;

import java.util.concurrent.atomic.AtomicReference;

/**
 * Fault-injection settings shared by all requests of one pod.
 * Each pod keeps its own settings, which is a nice thing to notice in Kubernetes.
 */
@Component
public class ChaosSettings {

    public record Config(double errorRate, long latencyMs) {
        public Config {
            if (errorRate < 0 || errorRate > 1) {
                throw new IllegalArgumentException("errorRate must be between 0 and 1");
            }
            if (latencyMs < 0 || latencyMs > 10_000) {
                throw new IllegalArgumentException("latencyMs must be between 0 and 10000");
            }
        }

        static Config off() {
            return new Config(0, 0);
        }
    }

    private final AtomicReference<Config> current = new AtomicReference<>(Config.off());

    public Config get() {
        return current.get();
    }

    public void set(Config config) {
        current.set(config);
    }

    public void reset() {
        current.set(Config.off());
    }
}
