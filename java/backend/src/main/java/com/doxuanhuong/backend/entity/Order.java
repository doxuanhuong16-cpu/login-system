package com.doxuanhuong.backend.entity;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.Column;
import jakarta.persistence.CascadeType;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "orders")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Order extends AuditableEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "customer_id")
    @JsonIgnore
    private Customer customer;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "order_status_id")
    @JsonIgnore
    private OrderStatus orderStatus;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "coupon_id")
    @JsonIgnore
    private Coupon coupon;

    @OneToMany(mappedBy = "order", cascade = CascadeType.ALL, orphanRemoval = true)
    @JsonIgnore
    private List<OrderItem> orderItems;

    @Column(name = "total_amount", nullable = false)
    @Builder.Default
    private BigDecimal totalAmount = BigDecimal.ZERO;

    @Column(name = "shipping_address", columnDefinition = "TEXT")
    private String shippingAddress;

    @Column(columnDefinition = "TEXT")
    private String note;

    @JsonProperty("customer_id")
    public UUID getCustomerId() {
        return customer != null ? customer.getId() : null;
    }

    @JsonProperty("customer_id")
    public void setCustomerId(UUID customerId) {
        if (customerId == null) {
            this.customer = null;
            return;
        }
        Customer value = new Customer();
        value.setId(customerId);
        this.customer = value;
    }

    @JsonProperty("order_status_id")
    public UUID getOrderStatusId() {
        return orderStatus != null ? orderStatus.getId() : null;
    }

    @JsonProperty("order_status_id")
    public void setOrderStatusId(UUID orderStatusId) {
        if (orderStatusId == null) {
            this.orderStatus = null;
            return;
        }
        OrderStatus value = new OrderStatus();
        value.setId(orderStatusId);
        this.orderStatus = value;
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

