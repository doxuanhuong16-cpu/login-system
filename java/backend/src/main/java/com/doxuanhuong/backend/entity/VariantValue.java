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
@Table(name = "variant_values")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class VariantValue extends AuditableEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "variant_id")
    @JsonIgnore
    private Variant variant;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "product_attribute_value_id")
    @JsonIgnore
    private ProductAttributeValue productAttributeValue;

    @Column(nullable = false, length = 255)
    private String value;

    @JsonProperty("variant_id")
    public UUID getVariantId() {
        return variant != null ? variant.getId() : null;
    }

    @JsonProperty("variant_id")
    public void setVariantId(UUID variantId) {
        if (variantId == null) {
            this.variant = null;
            return;
        }
        Variant variant = new Variant();
        variant.setId(variantId);
        this.variant = variant;
    }

    @JsonProperty("product_attribute_value_id")
    public UUID getProductAttributeValueId() {
        return productAttributeValue != null ? productAttributeValue.getId() : null;
    }

    @JsonProperty("product_attribute_value_id")
    public void setProductAttributeValueId(UUID productAttributeValueId) {
        if (productAttributeValueId == null) {
            this.productAttributeValue = null;
            return;
        }
        ProductAttributeValue value = new ProductAttributeValue();
        value.setId(productAttributeValueId);
        this.productAttributeValue = value;
    }
}

