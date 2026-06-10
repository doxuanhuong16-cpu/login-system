package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.Customer;
import com.doxuanhuong.backend.entity.CustomerAddress;
import java.util.UUID;

public record ShippingAddressResponse(
        UUID id,
        String fullName,
        String street,
        String addressLine1,
        String city,
        String state,
        String postalCode,
        String country,
        Boolean isDefault,
        Boolean defaultShippingAddress
) {
    public static ShippingAddressResponse from(CustomerAddress address) {
        String country = address.getCountry() == null
                ? "United States"
                : address.getCountry().getCountryName();
        return new ShippingAddressResponse(
                address.getId(),
                fullName(address),
                address.getAddressLine1(),
                address.getAddressLine1(),
                blankToDefault(address.getCity(), "Chino Hills"),
                blankToDefault(address.getState(), "CA"),
                blankToDefault(address.getPostalCode(), "91709"),
                country,
                address.getDefaultAddress(),
                address.getDefaultAddress()
        );
    }

    private static String fullName(CustomerAddress address) {
        if (address.getRecipientName() != null && !address.getRecipientName().isBlank()) {
            return address.getRecipientName().trim();
        }

        Customer customer = address.getCustomer();
        if (customer == null) {
            return "Jane Doe";
        }

        return (customer.getFirstName() + " " + customer.getLastName()).trim();
    }

    private static String blankToDefault(String value, String fallback) {
        if (value == null || value.isBlank()) {
            return fallback;
        }
        return value.trim();
    }
}
