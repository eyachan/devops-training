package dev.devopslab.taskapi.chaos;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class ChaosWebConfig implements WebMvcConfigurer {

    private final ChaosInterceptor interceptor;
    private final boolean enabled;

    public ChaosWebConfig(ChaosInterceptor interceptor, @Value("${chaos.enabled:false}") boolean enabled) {
        this.interceptor = interceptor;
        this.enabled = enabled;
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        if (enabled) {
            registry.addInterceptor(interceptor).addPathPatterns("/api/tasks", "/api/tasks/**");
        }
    }
}
