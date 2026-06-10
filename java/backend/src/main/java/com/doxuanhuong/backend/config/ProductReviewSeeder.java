package com.doxuanhuong.backend.config;

import com.doxuanhuong.backend.entity.Product;
import com.doxuanhuong.backend.entity.ProductReview;
import com.doxuanhuong.backend.repository.ProductRepository;
import com.doxuanhuong.backend.repository.ProductReviewRepository;
import java.time.OffsetDateTime;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.transaction.annotation.Transactional;

@Configuration
@RequiredArgsConstructor
public class ProductReviewSeeder {

    private final ProductRepository productRepository;
    private final ProductReviewRepository productReviewRepository;

    @Bean
    @Order(2)
    CommandLineRunner seedProductReviewData() {
        return args -> seed();
    }

    @Transactional
    void seed() {
        if (productReviewRepository.count() > 0) {
            addPhotosToExistingReviews();
            return;
        }

        String[] authors = {
                "Helene Moore",
                "Kate Doe",
                "Anna Tran",
                "Linh Nguyen",
                "Mia Parker",
                "Sofia Lee",
                "Emma Wilson",
                "Nora Smith"
        };
        String[] comments = {
                "The fabric feels soft and comfortable. It fits well and looks polished for everyday outfits.",
                "I like the cut and the color in person. It is easy to style with the rest of my wardrobe.",
                "The quality is better than expected for the price. I would recommend it for casual wear.",
                "Very comfortable after a full day outside. The sizing feels accurate and the material is not stiff.",
                "A clean basic piece that still looks fashionable. The stitching is neat and the fit is flattering.",
                "The item arrived looking exactly like the photos. It works well for both office and weekend looks.",
                "Nice shape and easy to layer. I would buy another color if it becomes available.",
                "It has become one of my favorite pieces this season. Simple, comfortable, and easy to wear."
        };

        for (Product product : productRepository.findAll()) {
            int reviewCount = 8;
            int ratingTotal = 0;
            for (int index = 0; index < reviewCount; index++) {
                int rating = seededRating(product.getSlug(), index);
                ratingTotal += rating;
                String photoUrls = photoUrls(index);
                OffsetDateTime createdAt = OffsetDateTime.now()
                        .minusDays(7L + index * 4L + Math.floorMod(product.getSlug().hashCode(), 9));

                ProductReview review = ProductReview.builder()
                        .product(product)
                        .rating(rating)
                        .comment(comments[index % comments.length])
                        .authorName(authors[index % authors.length])
                        .avatarUrl(null)
                        .photoUrls(photoUrls)
                        .withPhoto(photoUrls != null)
                        .helpfulCount(Math.floorMod(product.getSlug().hashCode() + index, 12))
                        .build();
                review.setCreatedAt(createdAt);
                review.setUpdatedAt(createdAt);
                productReviewRepository.save(review);
            }

            product.setReviewCount(reviewCount);
            product.setRating(Math.round((ratingTotal * 10.0) / reviewCount) / 10.0);
            productRepository.save(product);
        }
    }

    private void addPhotosToExistingReviews() {
        for (Product product : productRepository.findAll()) {
            List<ProductReview> reviews = productReviewRepository.findByProductIdOrderByCreatedAtDesc(product.getId());
            boolean changed = false;
            for (int index = 0; index < reviews.size(); index++) {
                ProductReview review = reviews.get(index);
                String photoUrls = photoUrls(index);
                if (photoUrls == null || (review.getPhotoUrls() != null && !review.getPhotoUrls().isBlank())) {
                    continue;
                }
                review.setPhotoUrls(photoUrls);
                review.setWithPhoto(true);
                productReviewRepository.save(review);
                changed = true;
            }
            if (changed) {
                product.setReviewCount(reviews.size());
                productRepository.save(product);
            }
        }
    }

    private String photoUrls(int index) {
        return switch (index) {
            case 0 -> "[\"/images/products/cloth1.jpg\",\"/images/products/cloth2.jpg\",\"/images/products/cloth3.jpg\"]";
            case 1 -> "[\"/images/products/cloth4.jpg\",\"/images/products/cloth5.jpg\"]";
            case 4 -> "[\"/images/products/cloth6.jpg\"]";
            default -> null;
        };
    }

    private int seededRating(String slug, int index) {
        int value = Math.floorMod(slug.hashCode() + index * 17, 10);
        if (value < 5) return 5;
        if (value < 8) return 4;
        if (value == 8) return 3;
        return 2;
    }
}

