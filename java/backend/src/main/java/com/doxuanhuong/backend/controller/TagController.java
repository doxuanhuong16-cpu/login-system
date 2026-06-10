package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.controller.ProductResponse;
import com.doxuanhuong.backend.controller.TagResponse;
import com.doxuanhuong.backend.repository.ProductRepository;
import com.doxuanhuong.backend.repository.TagRepository;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/tags")
@RequiredArgsConstructor
public class TagController {

    private final TagRepository tagRepository;
    private final ProductRepository productRepository;

    @GetMapping
    public List<TagResponse> findTags() {
        return tagRepository.findAll().stream()
                .sorted(Comparator.comparing(tag -> tag.getTagName().toLowerCase()))
                .map(TagResponse::from)
                .toList();
    }

    @GetMapping("/{id}/products")
    public List<ProductResponse> findProductsByTag(@PathVariable UUID id) {
        String tagName = tagRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Tag not found"))
                .getTagName();

        return productRepository.findCatalogProducts(true, null, tagName.toLowerCase(Locale.ROOT), null).stream()
                .map(ProductResponse::from)
                .toList();
    }
}

