package dev.devopslab.taskapi.task;

import java.time.Instant;

public record TaskResponse(Long id, String title, boolean done, Instant createdAt) {

    static TaskResponse from(Task task) {
        return new TaskResponse(task.getId(), task.getTitle(), task.isDone(), task.getCreatedAt());
    }
}
