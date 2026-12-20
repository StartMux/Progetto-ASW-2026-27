package asw.bettermusic.connessioni.connessionieventproducer;

import asw.bettermusic.eventoutbox.KafkaOutbox;
import asw.bettermusic.common.events.ConnessioneCreatedEvent;
import asw.bettermusic.common.events.ConnessioneDeletedEvent;
import org.springframework.stereotype.Component;

@Component
public class ConnessioniEventKafkaProducer {
    private final KafkaOutbox outbox;

    public ConnessioniEventKafkaProducer(KafkaOutbox outbox) {
        this.outbox = outbox;
    }

    public void publishCreated(ConnessioneCreatedEvent event) {
        outbox.append("connessioni", event.id(), event);
    }

    public void publishDeleted(ConnessioneDeletedEvent event) {
        outbox.append("connessioni", event.id(), event);
    }
}
