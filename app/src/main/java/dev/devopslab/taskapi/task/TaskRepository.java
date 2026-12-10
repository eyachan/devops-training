package dev.devopslab.taskapi.task;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface TaskRepository extends JpaRepository<Task, Long> {

    /** Newest 50 tasks, so the list endpoint stays fast during load tests. */
    List<Task> findTop50ByOrderByIdDesc();
}
