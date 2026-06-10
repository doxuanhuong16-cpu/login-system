package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.Tag;
import java.util.UUID;

public record TagResponse(
        UUID id,
        String tagName,
        String icon
) {

    public static TagResponse from(Tag tag) {
        return new TagResponse(
                tag.getId(),
                tag.getTagName(),
                tag.getIcon()
        );
    }
}

