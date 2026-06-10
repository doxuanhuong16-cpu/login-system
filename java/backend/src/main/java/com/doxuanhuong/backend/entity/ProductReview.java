package com.doxuanhuong.backend.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(
        name = "product_reviews",
        indexes = {
                @Index(name = "idx_product_reviews_product_id", columnList = "product_id"),
                @Index(name = "idx_product_reviews_user_id", columnList = "user_id")
        }
)
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ProductReview extends AuditableEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "product_id", nullable = false)
    private Product product;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id")
    private User user;

    @Column(nullable = false)
    private Integer rating;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String comment;

    @Column(name = "author_name", nullable = false, length = 255)
    private String authorName;

    @Column(name = "avatar_url", columnDefinition = "TEXT")
    private String avatarUrl;

    @Column(name = "photo_urls", columnDefinition = "TEXT")
    private String photoUrls;

    @Column(name = "with_photo", nullable = false)
    private Boolean withPhoto;

    @Column(name = "helpful_count", nullable = false)
    private Integer helpfulCount;

    @Override
    public void onCreate() {
        super.onCreate();
        applyDefaults();
    }

    @Override
    public void onUpdate() {
        super.onUpdate();
        applyDefaults();
    }

    private void applyDefaults() {
        if (rating == null) {
            rating = 5;
        }
        rating = Math.max(1, Math.min(5, rating));
        if (comment == null) {
            comment = "";
        }
        if (authorName == null || authorName.isBlank()) {
            authorName = user == null ? "Customer" : user.getFullName();
        }
        if (withPhoto == null) {
            withPhoto = photoUrls != null && !photoUrls.isBlank();
        }
        if (helpfulCount == null) {
            helpfulCount = 0;
        }
    }
}

