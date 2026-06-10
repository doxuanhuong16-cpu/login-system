package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.repository.UserRepository;
import com.doxuanhuong.backend.controller.BagItemQuantityRequest;
import com.doxuanhuong.backend.controller.BagItemRequest;
import com.doxuanhuong.backend.controller.BagItemResponse;
import com.doxuanhuong.backend.controller.BagResponse;
import com.doxuanhuong.backend.entity.BagItem;
import com.doxuanhuong.backend.entity.Product;
import com.doxuanhuong.backend.repository.BagItemRepository;
import com.doxuanhuong.backend.repository.ProductRepository;
import jakarta.validation.Valid;
import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/bag")
@RequiredArgsConstructor
public class BagController {

    private final BagItemRepository bagItemRepository;
    private final ProductRepository productRepository;
    private final UserRepository userRepository;

    @GetMapping
    public BagResponse findBag(Authentication authentication) {
        User user = resolveCurrentUser(authentication);
        List<BagItemResponse> items = bagItemRepository.findByUserOrderByCreatedAtDesc(user).stream()
                .map(BagItemResponse::from)
                .toList();
        BigDecimal totalAmount = items.stream()
                .map(BagItemResponse::lineTotal)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        return new BagResponse(items, totalAmount);
    }

    @PostMapping("/{productId}")
    @Transactional
    public BagItemResponse addToBag(
            @PathVariable UUID productId,
            @RequestBody(required = false) BagItemRequest request,
            Authentication authentication
    ) {
        User user = resolveCurrentUser(authentication);
        Product product = productRepository.findWithTagsById(productId)
                .orElseThrow(() -> new RuntimeException("Product not found"));
        String selectedSize = normalize(request == null ? null : request.selectedSize());
        String selectedColor = normalize(request == null ? null : request.selectedColor());
        int quantityToAdd = request == null || request.quantity() == null || request.quantity() < 1
                ? 1
                : request.quantity();

        BagItem bagItem = bagItemRepository
                .findByUserAndProductAndSelectedSizeAndSelectedColor(user, product, selectedSize, selectedColor)
                .orElseGet(() -> BagItem.builder()
                        .user(user)
                        .product(product)
                        .selectedSize(selectedSize)
                        .selectedColor(selectedColor)
                        .quantity(0)
                        .build());

        bagItem.setQuantity(bagItem.getQuantity() + quantityToAdd);
        return BagItemResponse.from(bagItemRepository.save(bagItem));
    }

    @PutMapping("/items/{bagItemId}")
    @Transactional
    public BagItemResponse updateQuantity(
            @PathVariable UUID bagItemId,
            @Valid @RequestBody BagItemQuantityRequest request,
            Authentication authentication
    ) {
        User user = resolveCurrentUser(authentication);
        BagItem bagItem = bagItemRepository.findByUserAndId(user, bagItemId)
                .orElseThrow(() -> new RuntimeException("Bag item not found"));

        bagItem.setQuantity(request.quantity());
        return BagItemResponse.from(bagItemRepository.save(bagItem));
    }

    @DeleteMapping("/items/{bagItemId}")
    @Transactional
    public void removeFromBag(
            @PathVariable UUID bagItemId,
            Authentication authentication
    ) {
        User user = resolveCurrentUser(authentication);
        bagItemRepository.deleteByUserAndId(user, bagItemId);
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

