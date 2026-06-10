package com.doxuanhuong.backend.service;

import com.doxuanhuong.backend.controller.ProductReviewRequest;
import com.doxuanhuong.backend.controller.ProductReviewResponse;
import com.doxuanhuong.backend.controller.ProductReviewsSummaryResponse;
import com.doxuanhuong.backend.entity.Product;
import com.doxuanhuong.backend.entity.ProductReview;
import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.repository.ProductRepository;
import com.doxuanhuong.backend.repository.ProductReviewRepository;
import com.doxuanhuong.backend.repository.UserRepository;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class ProductReviewService {

    private final ProductRepository productRepository;
    private final ProductReviewRepository productReviewRepository;
    private final UserRepository userRepository;

    @Transactional(readOnly = true)
    public ProductReviewsSummaryResponse findByProductId(UUID productId) {
        if (!productRepository.existsById(productId)) {
            throw new RuntimeException("Product not found");
        }

        return buildSummary(productReviewRepository.findByProductIdOrderByCreatedAtDesc(productId));
    }

    @Transactional(readOnly = true)
    public ProductReviewsSummaryResponse findByProductInfo(String productName, String brand) {
        Product product = findProductByInfo(productName, brand);
        return buildSummary(productReviewRepository.findByProductIdOrderByCreatedAtDesc(product.getId()));
    }

    @Transactional
    public ProductReviewResponse create(UUID productId, ProductReviewRequest request) {
        Product product = productRepository.findById(productId)
                .orElseThrow(() -> new RuntimeException("Product not found"));

        ProductReview review = saveReview(product, request);
        refreshProductRating(product);
        return ProductReviewResponse.from(review);
    }

    @Transactional
    public ProductReviewResponse create(ProductReviewRequest request) {
        Product product = request.productId() == null
                ? findProductByInfo(request.productName(), request.brand())
                : productRepository.findById(request.productId())
                        .orElseThrow(() -> new RuntimeException("Product not found"));

        ProductReview review = saveReview(product, request);
        refreshProductRating(product);
        return ProductReviewResponse.from(review);
    }

    private ProductReview saveReview(Product product, ProductReviewRequest request) {
        User user = currentUser();
        if (user == null) {
            throw new RuntimeException("Please login before writing a review");
        }
        if (productReviewRepository.existsByProductIdAndUserId(product.getId(), user.getId())) {
            throw new RuntimeException("You have already reviewed this product");
        }
        String authorName = resolveAuthorName(request, user);
        String avatarUrl = firstNonBlank(request.avatarUrl(), user == null ? null : user.getImage());
        String photoUrls = joinPhotoUrls(request.photoUrls());

        ProductReview review = ProductReview.builder()
                .product(product)
                .user(user)
                .rating(request.rating() == null ? 5 : request.rating())
                .comment(request.comment().trim())
                .authorName(authorName)
                .avatarUrl(avatarUrl)
                .photoUrls(photoUrls)
                .withPhoto(photoUrls != null && !photoUrls.isBlank())
                .helpfulCount(0)
                .build();

        return productReviewRepository.save(review);
    }

    private Product findProductByInfo(String productName, String brand) {
        if (productName == null || productName.isBlank()) {
            throw new RuntimeException("Product id or product name is required");
        }

        if (brand != null && !brand.isBlank()) {
            return productRepository
                    .findFirstByProductNameIgnoreCaseAndBrandIgnoreCase(productName.trim(), brand.trim())
                    .or(() -> productRepository.findFirstByProductNameIgnoreCase(productName.trim()))
                    .or(() -> productRepository.findFirstByProductNameContainingIgnoreCase(productName.trim()))
                    .orElseThrow(() -> new RuntimeException("Product not found"));
        }

        return productRepository.findFirstByProductNameIgnoreCase(productName.trim())
                .or(() -> productRepository.findFirstByProductNameContainingIgnoreCase(productName.trim()))
                .orElseThrow(() -> new RuntimeException("Product not found"));
    }

    private ProductReviewsSummaryResponse buildSummary(List<ProductReview> reviews) {
        LinkedHashMap<Integer, Integer> distribution = new LinkedHashMap<>();
        for (int stars = 1; stars <= 5; stars++) {
            distribution.put(stars, 0);
        }

        int ratingTotal = 0;
        for (ProductReview review : reviews) {
            int rating = Math.max(1, Math.min(5, review.getRating()));
            distribution.put(rating, distribution.get(rating) + 1);
            ratingTotal += rating;
        }

        int total = reviews.size();
        double average = total == 0 ? 0.0 : Math.round((ratingTotal * 10.0) / total) / 10.0;
        User user = currentUser();
        boolean currentUserReviewed = user != null
                && reviews.stream()
                        .anyMatch(review -> review.getUser() != null
                                && user.getId().equals(review.getUser().getId()));
        List<ProductReviewResponse> responses = reviews.stream()
                .map(ProductReviewResponse::from)
                .toList();

        return new ProductReviewsSummaryResponse(
                average,
                total,
                total,
                distribution,
                responses,
                currentUserReviewed
        );
    }

    private void refreshProductRating(Product product) {
        ProductReviewsSummaryResponse summary =
                buildSummary(productReviewRepository.findByProductIdOrderByCreatedAtDesc(product.getId()));
        if (summary.totalReviews() == 0) {
            product.setRating(0.0);
            product.setReviewCount(0);
        } else {
            product.setRating(summary.averageRating());
            product.setReviewCount(summary.totalReviews());
        }
        productRepository.save(product);
    }

    private User currentUser() {
        var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || authentication.getName() == null) {
            return null;
        }
        if (!authentication.isAuthenticated() || "anonymousUser".equals(authentication.getName())) {
            return null;
        }

        return userRepository.findByEmailIgnoreCase(authentication.getName()).orElse(null);
    }

    private String resolveAuthorName(ProductReviewRequest request, User user) {
        String requestedName = firstNonBlank(request.authorName(), null);
        if (requestedName != null) {
            return requestedName;
        }
        if (user != null && user.getFullName() != null && !user.getFullName().isBlank()) {
            return user.getFullName();
        }
        return "Customer";
    }

    private String joinPhotoUrls(List<String> photoUrls) {
        if (photoUrls == null || photoUrls.isEmpty()) {
            return null;
        }

        List<String> cleanUrls = photoUrls.stream()
                .filter(value -> value != null && !value.isBlank())
                .map(String::trim)
                .toList();
        if (cleanUrls.isEmpty()) {
            return null;
        }

        return toJsonStringArray(cleanUrls);
    }

    private String toJsonStringArray(List<String> values) {
        return values.stream()
                .map(value -> "\"" + escapeJson(value) + "\"")
                .reduce((left, right) -> left + "," + right)
                .map(value -> "[" + value + "]")
                .orElse("[]");
    }

    private String escapeJson(String value) {
        return value
                .replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\b", "\\b")
                .replace("\f", "\\f")
                .replace("\n", "\\n")
                .replace("\r", "\\r")
                .replace("\t", "\\t");
    }

    private String firstNonBlank(String value, String fallback) {
        if (value != null && !value.isBlank()) {
            return value.trim();
        }
        if (fallback != null && !fallback.isBlank()) {
            return fallback.trim();
        }
        return null;
    }
}

