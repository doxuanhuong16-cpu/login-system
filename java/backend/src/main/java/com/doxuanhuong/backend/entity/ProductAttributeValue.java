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
@Table(name = "product_attribute_values")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ProductAttributeValue {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "product_attribute_id", nullable = false)
    @JsonIgnore
    private ProductAttribute productAttribute;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "attribute_value_id", nullable = false)
    @JsonIgnore
    private AttributeValue attributeValue;

    @JsonProperty("product_attribute_id")
    public UUID getProductAttributeId() {
        return productAttribute != null ? productAttribute.getId() : null;
    }

    @JsonProperty("product_attribute_id")
    public void setProductAttributeId(UUID productAttributeId) {
        if (productAttributeId == null) {
            this.productAttribute = null;
            return;
        }
        ProductAttribute value = new ProductAttribute();
        value.setId(productAttributeId);
        this.productAttribute = value;
    }

    @JsonProperty("attribute_value_id")
    public UUID getAttributeValueId() {
        return attributeValue != null ? attributeValue.getId() : null;
    }

    @JsonProperty("attribute_value_id")
    public void setAttributeValueId(UUID attributeValueId) {
        if (attributeValueId == null) {
            this.attributeValue = null;
            return;
        }
        AttributeValue value = new AttributeValue();
        value.setId(attributeValueId);
        this.attributeValue = value;
    }
}

