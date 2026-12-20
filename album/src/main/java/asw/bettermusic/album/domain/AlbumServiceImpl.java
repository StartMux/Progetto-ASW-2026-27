package asw.bettermusic.album.domain;

import asw.bettermusic.album.albumeventproducer.AlbumEventKafkaProducer;
import asw.bettermusic.common.events.AlbumCreatedEvent;

import org.springframework.stereotype.Service;

import java.util.*;
import org.springframework.transaction.annotation.Transactional;


@Service
public class AlbumServiceImpl implements AlbumService {

	private final AlbumRepository albumRepository;
	private final AlbumEventKafkaProducer albumEventProducer;

	public AlbumServiceImpl(AlbumRepository albumRepository, AlbumEventKafkaProducer albumEventProducer) {
		this.albumRepository = albumRepository;
		this.albumEventProducer = albumEventProducer;
	}

	/* Creazione di un nuovo Album */
	@Transactional
	public Album createAlbum(String titolo, String artista, Set<String> generi) {
		Album existing = getAlbum(titolo, artista);
		if (existing != null) {
			return null;
		}
		Album album = albumRepository.save(new Album(titolo, artista, generi));
		albumEventProducer.publish(new AlbumCreatedEvent(
				album.getId(), album.getTitolo(), album.getArtista(), album.getGeneri()));
		return album;
	}

	/* Trova un album, dato l'id. */
	public Album getAlbum(Long id) {
		if (id == null) {
			return null;
		}
		return albumRepository.findById(id).orElse(null);
	}

	/* Trova un album, dati titolo e artista. */
	public Album getAlbum(String titolo, String artista) {
		return albumRepository.findByTitoloAndArtista(titolo, artista).orElse(null);
	}

	/* Trova tutti gli album. */
	public Collection<Album> getAlbum() {
		return albumRepository.findAll();
	}

	/* Trova tutti gli album di un artista. */
	public Collection<Album> getAlbumByArtista(String artista) {
		return albumRepository.findByArtista(artista);
	}

	/* Trova tutti gli album di un genere. */
	public Collection<Album> getAlbumByGenere(String genere) {
		return albumRepository.findByGenere(genere);
	}

}
