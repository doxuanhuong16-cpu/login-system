package com.doxuanhuong.backend.entity;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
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
@Table(name = "product_coupons")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ProductCoupon {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "product_id", nullable = false)
    @JsonIgnore
    private Product product;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "coupon_id", nullable = false)
    @JsonIgnore
    private Coupon coupon;

    @JsonProperty("product_id")
    public UUID getProductId() {
        return product != null ? product.getId() : null;
    }

    @JsonProperty("product_id")
    public void setProductId(UUID productId) {
        if (productId == null) {
            this.product = null;
            return;
        }
        Product value = new Product();
        value.setId(productId);
        this.product = value;
    }

    @JsonProperty("coupon_id")
    public UUID getCouponId() {
        return coupon != null ? coupon.getId() : null;
    }

    @JsonProperty("coupon_id")
    public void setCouponId(UUID couponId) {
        if (couponId == null) {
            this.coupon = null;
            return;
        }
        Coupon value = new Coupon();
        value.setId(couponId);
        this.coupon = value;
    }
}

