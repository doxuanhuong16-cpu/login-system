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
import java.math.BigDecimal;
import java.util.UUID;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "product_shipping_info")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ProductShippingInfo extends AuditableEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "product_id", nullable = false)
    @JsonIgnore
    private Product product;

    @Column(nullable = false)
    @Builder.Default
    private BigDecimal weight = BigDecimal.ZERO;

    @Column(name = "weight_unit", length = 10)
    private String weightUnit;

    @Column(nullable = false)
    @Builder.Default
    private BigDecimal volume = BigDecimal.ZERO;

    @Column(name = "volume_unit", length = 10)
    private String volumeUnit;

    @Column(name = "dimension_width", nullable = false)
    @Builder.Default
    private BigDecimal dimensionWidth = BigDecimal.ZERO;

    @Column(name = "dimension_height", nullable = false)
    @Builder.Default
    private BigDecimal dimensionHeight = BigDecimal.ZERO;

    @Column(name = "dimension_depth", nullable = false)
    @Builder.Default
    private BigDecimal dimensionDepth = BigDecimal.ZERO;

    @Column(name = "dimension_unit", length = 10)
    private String dimensionUnit;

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
}

