package com.doxuanhuong.backend.controller;

public record ShippingAddressRequest(
        String fullName,
        String recipientName,
        String street,
        String address,
        String addressLine1,
        String city,
        String state,
        String province,
        String postalCode,
        String zip,
        String country,
        Boolean defaultShippingAddress
) {
}
