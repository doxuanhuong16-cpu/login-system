package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.controller.ProductResponse;
import com.doxuanhuong.backend.controller.UpdateProductRequest;
import com.doxuanhuong.backend.controller.UpdateProductTagRequest;
import com.doxuanhuong.backend.controller.UpdateProductTypeRequest;
import com.doxuanhuong.backend.repository.ProductRepository;
import com.doxuanhuong.backend.entity.Tag;
import com.doxuanhuong.backend.repository.TagRepository;
import jakarta.validation.Valid;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/products")
@RequiredArgsConstructor
public class ProductController {

    private final ProductRepository productRepository;
    private final TagRepository tagRepository;

    @GetMapping
    public List<ProductResponse> findProducts(
            @RequestParam(required = false) String type,
            @RequestParam(required = false) String tag,
            @RequestParam(required = false) String category,
            @RequestParam(required = false) String sort,
            @RequestParam(defaultValue = "true") Boolean published
    ) {
        List<com.doxuanhuong.backend.entity.Product> products = productRepository.findCatalogProducts(
                published,
                normalizeProductTypeFilter(type),
                normalizeFilter(tag),
                normalizeCategoryFilter(category)
        );

        return sortProducts(products, sort).stream()
                .map(ProductResponse::from)
                .toList();
    }

    @GetMapping("/{id}")
    public ProductResponse findProduct(@PathVariable UUID id) {
        return productRepository.findWithTagsById(id)
                .map(ProductResponse::from)
                .orElseThrow(() -> new RuntimeException("Product not found"));
    }

    @GetMapping("/{id}/recommendations")
    public List<ProductResponse> findRecommendations(
            @PathVariable UUID id,
            @RequestParam(defaultValue = "12") Integer limit
    ) {
        if (!productRepository.existsById(id)) {
            throw new RuntimeException("Product not found");
        }

        int safeLimit = Math.max(1, Math.min(limit, 20));
        return productRepository.findRecommendationsByProductId(id, PageRequest.of(0, safeLimit)).stream()
                .map(ProductResponse::from)
                .toList();
    }

    @GetMapping("/slug/{slug}")
    public ProductResponse findProductBySlug(@PathVariable String slug) {
        return productRepository.findBySlug(slug)
                .map(ProductResponse::from)
                .orElseThrow(() -> new RuntimeException("Product not found"));
    }

    @PutMapping("/{id}/type")
    public ProductResponse updateProductType(
            @PathVariable UUID id,
            @Valid @RequestBody UpdateProductTypeRequest request
    ) {
        var product = productRepository.findWithTagsById(id)
                .orElseThrow(() -> new RuntimeException("Product not found"));

        product.setProductType(normalizeRequiredType(request.productType()));
        return ProductResponse.from(productRepository.save(product));
    }

    @PutMapping("/{id}/tag")
    public ProductResponse updateProductTag(
            @PathVariable UUID id,
            @Valid @RequestBody UpdateProductTagRequest request
    ) {
        var product = productRepository.findWithTagsById(id)
                .orElseThrow(() -> new RuntimeException("Product not found"));

        String normalizedTag = normalizeRequiredType(request.tag());
        if (!"new".equals(normalizedTag) && !"sale".equals(normalizedTag)) {
            throw new RuntimeException("Tag must be new or sale");
        }

        Tag tag = tagRepository.findByTagNameIgnoreCase(normalizedTag)
                .orElseThrow(() -> new RuntimeException("Tag not found"));

        product.getTags().removeIf(existingTag -> {
            String tagName = existingTag.getTagName();
            return tagName != null
                    && ("new".equalsIgnoreCase(tagName) || "sale".equalsIgnoreCase(tagName));
        });
        product.getTags().add(tag);
        product.setProductType(normalizedTag);

        return ProductResponse.from(productRepository.save(product));
    }

    @PutMapping("/{id}")
    public ProductResponse updateProduct(
            @PathVariable UUID id,
            @Valid @RequestBody UpdateProductRequest request
    ) {
        var product = productRepository.findWithTagsById(id)
                .orElseThrow(() -> new RuntimeException("Product not found"));

        product.setProductName(request.productName());
        product.setSalePrice(request.salePrice());
        product.setComparePrice(request.comparePrice());
        if (request.image() != null) {
            product.setImage(request.image());
        }
        if (request.productType() != null) {
            product.setProductType(normalizeRequiredType(request.productType()));
        }
        if (request.shortDescription() != null) {
            product.setShortDescription(request.shortDescription());
        }
        if (request.productDescription() != null) {
            product.setProductDescription(request.productDescription());
        }
        if (request.tags() != null) {
            product.getTags().clear();
            for (String tagName : request.tags()) {
                if (tagName == null || tagName.isBlank()) continue;
                Tag tag = tagRepository.findByTagNameIgnoreCase(tagName.trim())
                        .orElseGet(() -> tagRepository.save(Tag.builder().tagName(tagName.trim()).build()));
                product.getTags().add(tag);
            }
        }

        // Force recalculation of slug by setting it to null (it will be calculated in @PreUpdate)
        product.setSlug(null);

        return ProductResponse.from(productRepository.save(product));
    }

    private String normalizeFilter(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }

        return value.trim().toLowerCase(Locale.ROOT);
    }

    private String normalizeCategoryFilter(String value) {
        String normalized = normalizeFilter(value);
        if (normalized == null) {
            return null;
        }

        return normalized
                .replace("’", "'")
                .replaceFirst("^women's\\s+", "")
                .replaceFirst("^womens\\s+", "")
                .replaceFirst("^women\\s+", "");
    }

    private String normalizeRequiredType(String value) {
        String normalized = normalizeFilter(value);
        if (normalized == null) {
            throw new RuntimeException("Product type is required");
        }

        return normalized;
    }

    private String normalizeProductTypeFilter(String value) {
        String normalized = normalizeFilter(value);
        if (normalized == null) {
            return null;
        }

        return switch (normalized) {
            case "new", "sale", "normal", "simple", "variable" -> normalized;
            default -> null;
        };
    }

    private List<com.doxuanhuong.backend.entity.Product> sortProducts(
            List<com.doxuanhuong.backend.entity.Product> products,
            String sort
    ) {
        String normalized = normalizeFilter(sort);
        if (normalized == null) {
            return products;
        }

        Comparator<com.doxuanhuong.backend.entity.Product> priceComparator =
                Comparator.comparing(com.doxuanhuong.backend.entity.Product::getSalePrice);

        return switch (normalized) {
            case "price_asc", "price-lowest-to-high", "price-low-to-high", "lowest" ->
                    products.stream().sorted(priceComparator).toList();
            case "price_desc", "price-highest-to-low", "price-high-to-low", "highest" ->
                    products.stream().sorted(priceComparator.reversed()).toList();
            default -> products;
        };
    }
}

