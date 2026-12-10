package dev.devopslab.taskapi.chaos;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

/**
 * Lab-only endpoint to break the app on purpose:
 *   POST   /api/chaos  {"errorRate":0.2,"latencyMs":300}
 *   GET    /api/chaos
 *   DELETE /api/chaos  (back to normal)
 * Turned off unless chaos.enabled=true (env var CHAOS_ENABLED=true).
 */
@RestController
@RequestMapping("/api/chaos")
public class ChaosController {

    private final ChaosSettings settings;
    private final boolean enabled;

    public ChaosController(ChaosSettings settings, @Value("${chaos.enabled:false}") boolean enabled) {
        this.settings = settings;
        this.enabled = enabled;
    }

    @GetMapping
    public ChaosSettings.Config get() {
        requireEnabled();
        return settings.get();
    }

    @PostMapping
    public ChaosSettings.Config set(@RequestBody ChaosSettings.Config config) {
        requireEnabled();
        settings.set(config);
        return settings.get();
    }

    @DeleteMapping
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void reset() {
        requireEnabled();
        settings.reset();
    }

    private void requireEnabled() {
        if (!enabled) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND);
        }
    }
}
