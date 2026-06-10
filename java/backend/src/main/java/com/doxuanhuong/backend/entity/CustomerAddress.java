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
@Table(name = "customer_addresses")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class CustomerAddress extends AuditableEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "customer_id")
    @JsonIgnore
    private Customer customer;

    @Column(name = "recipient_name", length = 150)
    private String recipientName;

    @Column(name = "address_line_1", nullable = false, columnDefinition = "TEXT")
    private String addressLine1;

    @Column(name = "address_line_2", columnDefinition = "TEXT")
    private String addressLine2;

    @Column(length = 100)
    private String city;

    @Column(length = 100)
    private String state;

    @Column(name = "postal_code", length = 50)
    private String postalCode;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "country_id")
    @JsonIgnore
    private Country country;

    @Column(name = "default_address", nullable = false)
    @Builder.Default
    private Boolean defaultAddress = false;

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

