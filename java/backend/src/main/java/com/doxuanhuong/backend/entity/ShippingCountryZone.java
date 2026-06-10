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
@Table(name = "shipping_country_zones")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ShippingCountryZone {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "shipping_zone_id", nullable = false)
    @JsonIgnore
    private ShippingZone shippingZone;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "country_id", nullable = false)
    @JsonIgnore
    private Country country;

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

    @JsonProperty("country_id")
    public UUID getCountryId() {
        return country != null ? country.getId() : null;
    }

    @JsonProperty("country_id")
    public void setCountryId(UUID countryId) {
        if (countryId == null) {
            this.country = null;
            return;
        }
        Country value = new Country();
        value.setId(countryId);
        this.country = value;
    }
}

