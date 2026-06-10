package com.doxuanhuong.backend.config;

import com.doxuanhuong.backend.jwt.JwtAuthenticationFilter;
import jakarta.servlet.http.HttpServletRequest;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.oauth2.client.registration.ClientRegistrationRepository;
import org.springframework.security.oauth2.client.web.DefaultOAuth2AuthorizationRequestResolver;
import org.springframework.security.oauth2.client.web.OAuth2AuthorizationRequestResolver;
import org.springframework.security.oauth2.core.endpoint.OAuth2AuthorizationRequest;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.servlet.util.matcher.PathPatternRequestMatcher;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;
import org.springframework.web.util.UriComponentsBuilder;

@Configuration
@RequiredArgsConstructor
public class SecurityConfig {

    public static final String OAUTH2_MODE_SESSION_PREFIX = "oauth2_mode_";

    private final JwtAuthenticationFilter jwtAuthenticationFilter;
    private final OAuth2SuccessHandler oAuth2SuccessHandler;
    private final OAuth2FailureHandler oAuth2FailureHandler;
    private final ClientRegistrationRepository clientRegistrationRepository;

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
                .cors(Customizer.withDefaults())
                .csrf(csrf -> csrf.disable())
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers(
                                PathPatternRequestMatcher.pathPattern("/api/auth/**"),
                                PathPatternRequestMatcher.pathPattern("/api/products/**"),
                                PathPatternRequestMatcher.pathPattern("/api/reviews/**"),
                                PathPatternRequestMatcher.pathPattern("/api/tags/**"),
                                PathPatternRequestMatcher.pathPattern("/api/categories/**"),
                                PathPatternRequestMatcher.pathPattern("/api/coupons/**"),
                                PathPatternRequestMatcher.pathPattern("/api/roles/**"),
                                PathPatternRequestMatcher.pathPattern("/oauth2/**"),
                                PathPatternRequestMatcher.pathPattern("/login/**"),
                                PathPatternRequestMatcher.pathPattern("/images/**"),
                                PathPatternRequestMatcher.pathPattern("/css/**"),
                                PathPatternRequestMatcher.pathPattern("/js/**"),
                                PathPatternRequestMatcher.pathPattern("/webjars/**"),
                                PathPatternRequestMatcher.pathPattern("/favicon.ico"),
                                PathPatternRequestMatcher.pathPattern("/error")
                        ).permitAll()
                        .anyRequest().authenticated()
                )
                .oauth2Login(oauth2 -> oauth2
                        .authorizationEndpoint(authorization -> authorization
                                .authorizationRequestResolver(
                                        authorizationRequestResolver()
                                )
                        )
                        .successHandler(oAuth2SuccessHandler)
                        .failureHandler(oAuth2FailureHandler)
                )
                .addFilterBefore(
                        jwtAuthenticationFilter,
                        UsernamePasswordAuthenticationFilter.class
                );

        return http.build();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration configuration = new CorsConfiguration();
        configuration.setAllowedOriginPatterns(List.of(
                "https://flutter-lab102.web.app",
                "https://urethane-small-gown.ngrok-free.dev",
                "https://*.trycloudflare.com",
                "https://*.ngrok-free.dev",
                "https://*.ngrok-free.app",
                "https://*.ngrok.app",
                "http://localhost:*",
                "http://127.0.0.1:*",
                "http://172.16.6.241:*",
                "http://192.168.*:*",
                "http://172.*:*",
                "http://10.*:*"
        ));
        configuration.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS"));
        configuration.setAllowedHeaders(List.of("*"));
        configuration.setAllowCredentials(true);

        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", configuration);
        return source;
    }

    private OAuth2AuthorizationRequestResolver authorizationRequestResolver() {
        DefaultOAuth2AuthorizationRequestResolver defaultResolver =
                new DefaultOAuth2AuthorizationRequestResolver(
                        clientRegistrationRepository,
                        "/oauth2/authorization"
                );

        return new OAuth2AuthorizationRequestResolver() {
            @Override
            public OAuth2AuthorizationRequest resolve(HttpServletRequest request) {
                rememberOAuth2Mode(request, extractClientRegistrationId(request));
                return customizeGoogleRequest(defaultResolver.resolve(request), request);
            }

            @Override
            public OAuth2AuthorizationRequest resolve(
                    HttpServletRequest request,
                    String clientRegistrationId
            ) {
                rememberOAuth2Mode(request, clientRegistrationId);
                return customizeGoogleRequest(
                        defaultResolver.resolve(request, clientRegistrationId),
                        clientRegistrationId
                );
            }
        };
    }

    private void rememberOAuth2Mode(HttpServletRequest request, String clientRegistrationId) {
        if (clientRegistrationId == null || clientRegistrationId.isBlank()) {
            return;
        }

        String mode = request.getParameter("mode");
        if ("signup".equalsIgnoreCase(mode)) {
            request.getSession().setAttribute(OAUTH2_MODE_SESSION_PREFIX + clientRegistrationId, "signup");
        } else if (mode != null) {
            request.getSession().removeAttribute(OAUTH2_MODE_SESSION_PREFIX + clientRegistrationId);
        }
    }

    private String extractClientRegistrationId(HttpServletRequest request) {
        String uri = request.getRequestURI();
        int slashIndex = uri.lastIndexOf('/');
        if (slashIndex < 0 || slashIndex == uri.length() - 1) {
            return null;
        }

        return uri.substring(slashIndex + 1);
    }

    private OAuth2AuthorizationRequest customizeGoogleRequest(
            OAuth2AuthorizationRequest authorizationRequest,
            HttpServletRequest request
    ) {
        if (authorizationRequest == null || !request.getRequestURI().endsWith("/google")) {
            return authorizationRequest;
        }

        return withGoogleAccountSelection(authorizationRequest);
    }

    private OAuth2AuthorizationRequest customizeGoogleRequest(
            OAuth2AuthorizationRequest authorizationRequest,
            String clientRegistrationId
    ) {
        if (authorizationRequest == null || !"google".equals(clientRegistrationId)) {
            return authorizationRequest;
        }

        return withGoogleAccountSelection(authorizationRequest);
    }

    private OAuth2AuthorizationRequest withGoogleAccountSelection(
            OAuth2AuthorizationRequest authorizationRequest
    ) {
        Map<String, Object> additionalParameters = new LinkedHashMap<>(
                authorizationRequest.getAdditionalParameters()
        );
        additionalParameters.put("prompt", "select_account");

        String authorizationRequestUri = UriComponentsBuilder
                .fromUriString(authorizationRequest.getAuthorizationRequestUri())
                .replaceQueryParam("prompt", "select_account")
                .build(true)
                .toUriString();

        return OAuth2AuthorizationRequest
                .from(authorizationRequest)
                .additionalParameters(additionalParameters)
                .authorizationRequestUri(authorizationRequestUri)
                .build();
    }
}

