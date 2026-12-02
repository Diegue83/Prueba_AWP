package com.proyecto.servicios.config;

import com.proyecto.servicios.security.AutenticacionInterceptor;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class SeguridadWebConfig implements WebMvcConfigurer {

    private final AutenticacionInterceptor autenticacionInterceptor;

    public SeguridadWebConfig(AutenticacionInterceptor autenticacionInterceptor) {
        this.autenticacionInterceptor = autenticacionInterceptor;
    }

    /** CORS abierto: cualquier origen, método y encabezado. */
    @Override
    public void addCorsMappings(CorsRegistry registry) {
        registry.addMapping("/**")
                .allowedOriginPatterns("*")
                .allowedMethods("*")
                .allowedHeaders("*")
                .maxAge(3600);
    }

    /** Protege clientes, cuentas, pagos, 2FA y rutas de desarrollo; el interceptor exceptúa el POST de alta. */
    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(autenticacionInterceptor)
                .addPathPatterns("/clientes", "/clientes/**", "/cuentas", "/cuentas/**",
                        "/pagos", "/pagos/**", "/2fa", "/2fa/**", "/dev/**");
    }
}
