package asw.bettermusic.recensioniseguite.event;

import asw.bettermusic.common.events.*;
import asw.bettermusic.recensioniseguite.domain.*;
import org.springframework.kafka.annotation.KafkaHandler;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Component;

@Component
@KafkaListener(groupId = "${spring.kafka.consumer.group-id}", topics = {"albums", "recensioni", "connessioni"})
public class RecensioniSeguiteEventConsumer {
    private final AlbumRepository albums;
    private final RecensioneRepository recensioni;
    private final ConnessioneRepository connessioni;

    public RecensioniSeguiteEventConsumer(AlbumRepository albums, RecensioneRepository recensioni,
                                         ConnessioneRepository connessioni) {
        this.albums = albums;
        this.recensioni = recensioni;
        this.connessioni = connessioni;
    }

    @KafkaHandler
    public void onAlbumCreated(AlbumCreatedEvent e) {
        albums.save(new Album(e.id(), e.titolo(), e.artista(), e.generi()));
    }

    @KafkaHandler
    public void onRecensioneCreated(RecensioneCreatedEvent e) {
        recensioni.save(new Recensione(e.id(), e.recensore(), e.albumId(), e.sunto()));
    }

    @KafkaHandler
    public void onRecensioneDeleted(RecensioneDeletedEvent e) {
        recensioni.deleteById(e.id());
    }

    @KafkaHandler
    public void onConnessioneCreated(ConnessioneCreatedEvent e) {
        connessioni.save(new Connessione(e.id(), e.utente(), e.seguito(), e.ruolo()));
    }

    @KafkaHandler
    public void onConnessioneDeleted(ConnessioneDeletedEvent e) {
        connessioni.deleteById(e.id());
    }
}
