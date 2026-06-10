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
@Table(name = "shipping_rates")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ShippingRate extends AuditableEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "shipping_zone_id")
    @JsonIgnore
    private ShippingZone shippingZone;

    @Column(name = "rate_name", nullable = false, length = 255)
    private String rateName;

    @Column(name = "weight_unit", length = 10)
    private String weightUnit;

    @Column(name = "min_value", nullable = false)
    @Builder.Default
    private BigDecimal minValue = BigDecimal.ZERO;

    @Column(name = "max_value")
    private BigDecimal maxValue;

    @Column(name = "no_max", nullable = false)
    @Builder.Default
    private Boolean noMax = true;

    @Column(nullable = false)
    @Builder.Default
    private BigDecimal price = BigDecimal.ZERO;

    @JsonProperty("shipping_zone_id")
    public UUID getShippingZoneId() {
        return shippingZone != null ? shippingZone.getId() : null;
    }

    @JsonProperty("shipping_zone_id")
    public void setShippingZoneId(UUID shippingZoneId) {
        if (shippingZoneId == null) {
            this.shippingZone = null;
            return;
        }
        ShippingZone value = new ShippingZone();
        value.setId(shippingZoneId);
        this.shippingZone = value;
    }
}

