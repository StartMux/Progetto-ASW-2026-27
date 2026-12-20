package asw.bettermusic.eventoutbox;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.apache.kafka.clients.producer.ProducerRecord;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;

@EnableScheduling
public class KafkaOutbox {
    private final JdbcTemplate jdbc;
    private final ObjectMapper json;
    private final KafkaTemplate<String, String> kafka;

    public KafkaOutbox(JdbcTemplate jdbc, ObjectMapper json, KafkaTemplate<String, String> kafka) {
        this.jdbc = jdbc;
        this.json = json;
        this.kafka = kafka;
    }

    @Transactional(propagation = Propagation.MANDATORY)
    public void append(String topic, Long id, Object event) {
        try {
            jdbc.update("insert into event_outbox (topic, entity_key, event_type, payload) values (?, ?, ?, ?)",
                    topic, id.toString(), event.getClass().getName(), json.writeValueAsString(event));
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("Impossibile serializzare l'evento", e);
        }
    }

    private record Pending(long id, String topic, String key, String type, String payload) {}

    @Scheduled(fixedDelay = 100)
    @Transactional
    public void publishNext() {
        var events = jdbc.query("select id, topic, entity_key, event_type, payload from event_outbox "
                        + "order by id fetch first 1 row only for update",
                (rs, i) -> new Pending(rs.getLong("id"), rs.getString("topic"),
                        rs.getString("entity_key"), rs.getString("event_type"), rs.getString("payload")));
        for (Pending event : events) {
            var record = new ProducerRecord<String, String>(event.topic(), event.key(), event.payload());
            record.headers().add("__TypeId__", event.type().getBytes(StandardCharsets.UTF_8));
            kafka.send(record).join();
            jdbc.update("delete from event_outbox where id = ?", event.id());
        }
    }
}
