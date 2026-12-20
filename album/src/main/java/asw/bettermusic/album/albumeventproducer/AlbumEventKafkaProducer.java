package asw.bettermusic.album.albumeventproducer;

import asw.bettermusic.eventoutbox.KafkaOutbox;
import asw.bettermusic.common.events.AlbumCreatedEvent;
import org.springframework.stereotype.Component;

@Component
public class AlbumEventKafkaProducer {
    private final KafkaOutbox outbox;

    public AlbumEventKafkaProducer(KafkaOutbox outbox) {
        this.outbox = outbox;
    }

    public void publish(AlbumCreatedEvent event) {
        outbox.append("albums", event.id(), event);
    }
}
