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
@Table(name = "order_items")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class OrderItem extends AuditableEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "order_id")
    @JsonIgnore
    private Order order;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "product_id")
    @JsonIgnore
    private Product product;

    @Column(nullable = false)
    @Builder.Default
    private Integer quantity = 1;

    @Column(name = "unit_price", nullable = false)
    @Builder.Default
    private BigDecimal unitPrice = BigDecimal.ZERO;

    @JsonProperty("order_id")
    public UUID getOrderId() {
        return order != null ? order.getId() : null;
    }

    @JsonProperty("order_id")
    public void setOrderId(UUID orderId) {
        if (orderId == null) {
            this.order = null;
            return;
        }
        Order value = new Order();
        value.setId(orderId);
        this.order = value;
    }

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

