package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.controller.ProductReviewRequest;
import com.doxuanhuong.backend.controller.ProductReviewResponse;
import com.doxuanhuong.backend.controller.ProductReviewsSummaryResponse;
import com.doxuanhuong.backend.service.ProductReviewService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequiredArgsConstructor
public class ProductReviewController {

    private final ProductReviewService productReviewService;

    @GetMapping("/api/products/{productId}/reviews")
    public ProductReviewsSummaryResponse findProductReviews(@PathVariable UUID productId) {
        return productReviewService.findByProductId(productId);
    }

    @PostMapping("/api/products/{productId}/reviews")
    public ProductReviewResponse createProductReview(
            @PathVariable UUID productId,
            @Valid @RequestBody ProductReviewRequest request
    ) {
        return productReviewService.create(productId, request);
    }

    @GetMapping("/api/reviews")
    public ProductReviewsSummaryResponse findReviewsByProductInfo(
            @RequestParam String productName,
            @RequestParam(required = false) String brand
    ) {
        return productReviewService.findByProductInfo(productName, brand);
    }

    @PostMapping("/api/reviews")
    public ProductReviewResponse createReview(@Valid @RequestBody ProductReviewRequest request) {
        return productReviewService.create(request);
    }
}

