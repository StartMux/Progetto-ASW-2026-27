package asw.bettermusic.recensioni.recensionieventlistener;

import asw.bettermusic.common.events.AlbumCreatedEvent;
import asw.bettermusic.recensioni.domain.Album;
import asw.bettermusic.recensioni.domain.AlbumRepository;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Component;

@Component
public class RecensioniEventKafkaListener {
    private final AlbumRepository albums;

    public RecensioniEventKafkaListener(AlbumRepository albums) {
        this.albums = albums;
    }

    @KafkaListener(groupId = "${spring.kafka.consumer.group-id}", topics = "albums")
    public void onAlbumCreated(AlbumCreatedEvent e) {
        albums.save(new Album(e.id(), e.titolo(), e.artista(), e.generi()));
    }
}
