package dev.devopslab.taskapi.chaos;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

import java.util.concurrent.ThreadLocalRandom;

/**
 * Adds latency and random 500 errors to /api/tasks calls.
 * It runs after Spring picked the controller method, so the metrics keep the real
 * "uri" label (for example /api/tasks/{id}) and the SLO queries see the errors.
 */
@Component
public class ChaosInterceptor implements HandlerInterceptor {

    private final ChaosSettings settings;

    public ChaosInterceptor(ChaosSettings settings) {
        this.settings = settings;
    }

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler)
            throws InterruptedException {
        ChaosSettings.Config config = settings.get();
        if (config.latencyMs() > 0) {
            Thread.sleep(config.latencyMs());
        }
        if (config.errorRate() > 0 && ThreadLocalRandom.current().nextDouble() < config.errorRate()) {
            throw new ChaosException();
        }
        return true;
    }
}
