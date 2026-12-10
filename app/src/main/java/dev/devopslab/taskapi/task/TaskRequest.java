package dev.devopslab.taskapi.task;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Body for POST and PUT. {@code done} is optional and ignored on create. */
public record TaskRequest(
        @NotBlank @Size(max = 200) String title,
        Boolean done) {
}
