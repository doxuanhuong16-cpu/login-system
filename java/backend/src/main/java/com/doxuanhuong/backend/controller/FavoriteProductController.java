package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.repository.UserRepository;
import com.doxuanhuong.backend.controller.FavoriteProductRequest;
import com.doxuanhuong.backend.controller.FavoriteProductResponse;
import com.doxuanhuong.backend.entity.FavoriteProduct;
import com.doxuanhuong.backend.entity.Product;
import com.doxuanhuong.backend.repository.FavoriteProductRepository;
import com.doxuanhuong.backend.repository.ProductRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/favorites")
@RequiredArgsConstructor
public class FavoriteProductController {

    private final FavoriteProductRepository favoriteProductRepository;
    private final ProductRepository productRepository;
    private final UserRepository userRepository;

    @GetMapping
    public List<FavoriteProductResponse> findFavorites(Authentication authentication) {
        User user = resolveCurrentUser(authentication);

        return favoriteProductRepository.findByUserOrderByCreatedAtDesc(user).stream()
                .map(FavoriteProductResponse::from)
                .toList();
    }

    @PostMapping("/{productId}")
    @Transactional
    public FavoriteProductResponse addFavorite(
            @PathVariable UUID productId,
            @RequestBody(required = false) FavoriteProductRequest request,
            Authentication authentication
    ) {
        User user = resolveCurrentUser(authentication);
        Product product = productRepository.findWithTagsById(productId)
                .orElseThrow(() -> new RuntimeException("Product not found"));

        FavoriteProduct favoriteProduct = favoriteProductRepository.findByUserAndProduct(user, product)
                .orElseGet(() -> FavoriteProduct.builder()
                        .user(user)
                        .product(product)
                        .build());

        if (request != null) {
            favoriteProduct.setSelectedSize(normalize(request.selectedSize()));
            favoriteProduct.setSelectedColor(normalize(request.selectedColor()));
        }

        return FavoriteProductResponse.from(favoriteProductRepository.save(favoriteProduct));
    }

    @DeleteMapping("/{productId}")
    @Transactional
    public void removeFavorite(
            @PathVariable UUID productId,
            Authentication authentication
    ) {
        User user = resolveCurrentUser(authentication);
        Product product = productRepository.findWithTagsById(productId)
                .orElseThrow(() -> new RuntimeException("Product not found"));

        favoriteProductRepository.deleteByUserAndProduct(user, product);
    }

    private User resolveCurrentUser(Authentication authentication) {
        if (authentication == null || authentication.getName() == null) {
            throw new RuntimeException("Authentication is required");
        }

        return userRepository.findByEmailIgnoreCase(authentication.getName())
                .orElseThrow(() -> new RuntimeException("User not found"));
    }

    private String normalize(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }

        return value.trim();
    }
}

