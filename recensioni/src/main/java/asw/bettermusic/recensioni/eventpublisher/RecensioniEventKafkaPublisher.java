package asw.bettermusic.recensioni.eventpublisher;

import asw.bettermusic.eventoutbox.KafkaOutbox;
import asw.bettermusic.common.events.RecensioneCreatedEvent;
import asw.bettermusic.common.events.RecensioneDeletedEvent;
import org.springframework.stereotype.Component;

@Component
public class RecensioniEventKafkaPublisher {
    private final KafkaOutbox outbox;

    public RecensioniEventKafkaPublisher(KafkaOutbox outbox) {
        this.outbox = outbox;
    }

    public void publish(RecensioneCreatedEvent event) {
        outbox.append("recensioni", event.id(), event);
    }

    public void publish(RecensioneDeletedEvent event) {
        outbox.append("recensioni", event.id(), event);
    }
}
