package com.doxuanhuong.backend.config;

import com.doxuanhuong.backend.entity.AuthProvider;
import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.jwt.JwtService;
import com.doxuanhuong.backend.repository.UserRepository;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.Authentication;
import org.springframework.security.oauth2.client.authentication.OAuth2AuthenticationToken;
import org.springframework.security.oauth2.core.user.OAuth2User;
import org.springframework.security.web.authentication.AuthenticationSuccessHandler;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;

@Component
@RequiredArgsConstructor
public class OAuth2SuccessHandler implements AuthenticationSuccessHandler {

    private final UserRepository userRepository;
    private final JwtService jwtService;

    @Value("${app.frontend-url}")
    private String frontendUrl;

    @Override
    public void onAuthenticationSuccess(
            HttpServletRequest request,
            HttpServletResponse response,
            Authentication authentication
    ) throws IOException, ServletException {

        OAuth2User oauthUser = (OAuth2User) authentication.getPrincipal();

        String email = oauthUser.getAttribute("email");
        String name = oauthUser.getAttribute("name");
        AuthProvider provider = resolveProvider(authentication);

        if (email == null) {
            email = resolveFallbackEmail(oauthUser, provider);
        }

        final String resolvedEmail = email;
        User user = userRepository.findByEmailIgnoreCase(resolvedEmail)
                .orElse(null);
        boolean signupMode = consumeSignupMode(request, authentication);

        if (signupMode) {
            if (user == null) {
                user = registerOAuthUser(resolvedEmail, name);
            }
            redirectToLoginAfterSignup(response, provider, resolvedEmail);
            return;
        }

        if (user == null) {
            redirectToLoginAccountNotFound(response, provider);
            return;
        }

        String token = jwtService.generateToken(user.getEmail());
        String encodedToken = URLEncoder.encode(token, StandardCharsets.UTF_8);
        String encodedEmail = URLEncoder.encode(user.getEmail(), StandardCharsets.UTF_8);

        response.sendRedirect(
                frontendUrl + "/#/oauth2/success?token=" + encodedToken + "&email=" + encodedEmail
        );
    }

    private boolean consumeSignupMode(HttpServletRequest request, Authentication authentication) {
        String registrationId = resolveRegistrationId(authentication);
        if (registrationId == null) {
            return false;
        }

        HttpSession session = request.getSession(false);
        if (session == null) {
            return false;
        }

        String key = SecurityConfig.OAUTH2_MODE_SESSION_PREFIX + registrationId;
        Object mode = session.getAttribute(key);
        session.removeAttribute(key);
        return "signup".equals(mode);
    }

    private User registerOAuthUser(String email, String name) {
        User newUser = User.builder()
                .email(email)
                .firstName(resolveFirstName(name))
                .lastName(resolveLastName(name))
                .passwordHash("")
                .active(true)
                .build();

        return userRepository.save(newUser);
    }

    private void redirectToSignup(
            HttpServletResponse response,
            String email,
            String name,
            AuthProvider provider
    ) throws IOException {
        String encodedEmail = URLEncoder.encode(email, StandardCharsets.UTF_8);
        String encodedName = URLEncoder.encode(name == null ? "" : name, StandardCharsets.UTF_8);
        String encodedProvider = URLEncoder.encode(provider.name().toLowerCase(), StandardCharsets.UTF_8);

        response.sendRedirect(
                frontendUrl
                        + "/#/signup?oauth=required"
                        + "&reason=account_not_found"
                        + "&message=tai_khoan_khong_ton_tai_vui_long_dang_ky"
                        + "&provider=" + encodedProvider
                        + "&email=" + encodedEmail
                        + "&name=" + encodedName
        );
    }

    private void redirectToLoginAccountNotFound(
            HttpServletResponse response,
            AuthProvider provider
    ) throws IOException {
        String encodedProvider = URLEncoder.encode(provider.name().toLowerCase(), StandardCharsets.UTF_8);

        response.sendRedirect(
                frontendUrl
                        + "/#/login?oauthLogin=account_not_found"
                        + "&message=tai_khoan_chua_dang_ky"
                        + "&provider=" + encodedProvider
        );
    }

    private void redirectToLoginAfterSignup(
            HttpServletResponse response,
            AuthProvider provider,
            String email
    ) throws IOException {
        String encodedProvider = URLEncoder.encode(provider.name().toLowerCase(), StandardCharsets.UTF_8);
        String encodedEmail = URLEncoder.encode(email, StandardCharsets.UTF_8);

        response.sendRedirect(
                frontendUrl
                        + "/#/login?oauthSignup=success"
                        + "&message=dang_ky_thanh_cong"
                        + "&provider=" + encodedProvider
                        + "&email=" + encodedEmail
        );
    }

    private AuthProvider resolveProvider(Authentication authentication) {
        String registrationId = resolveRegistrationId(authentication);
        if (registrationId != null) {
            return switch (registrationId.toLowerCase()) {
                case "facebook" -> AuthProvider.FACEBOOK;
                case "google" -> AuthProvider.GOOGLE;
                default -> throw new RuntimeException("Unsupported OAuth2 provider");
            };
        }

        throw new RuntimeException("Unsupported OAuth2 authentication");
    }

    private String resolveRegistrationId(Authentication authentication) {
        if (authentication instanceof OAuth2AuthenticationToken oauth2Token) {
            return oauth2Token.getAuthorizedClientRegistrationId();
        }

        return null;
    }

    private String resolveFallbackEmail(OAuth2User oauthUser, AuthProvider provider) {
        String id = oauthUser.getAttribute("id");
        if (id == null || id.isBlank()) {
            throw new RuntimeException("Cannot get user id from OAuth2 provider");
        }

        return provider.name().toLowerCase() + "_" + id + "@oauth.local";
    }

    private String resolveFirstName(String fullName) {
        if (fullName == null || fullName.isBlank()) {
            return "Staff";
        }

        return fullName.trim().split("\\s+", 2)[0];
    }

    private String resolveLastName(String fullName) {
        if (fullName == null || fullName.isBlank()) {
            return "";
        }

        String[] parts = fullName.trim().split("\\s+", 2);
        return parts.length > 1 ? parts[1] : "";
    }
}

