package asw.bettermusic.recensioni.domain;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import asw.bettermusic.common.events.RecensioneDeletedEvent;
import org.springframework.beans.factory.annotation.Autowired;

import java.util.*;
import java.util.logging.Logger;
import asw.bettermusic.common.events.RecensioneCreatedEvent;
import asw.bettermusic.recensioni.eventpublisher.RecensioniEventKafkaPublisher;

@Service
public class RecensioniServiceImpl implements RecensioniService {

	@Autowired
	private RecensioniRepository recensioniRepository;

	@Autowired
	private AlbumService albumService;

	@Autowired
	private RecensioniEventKafkaPublisher recensioniEventPublisher;

	private final Logger logger = Logger.getLogger(this.getClass().toString());

	/* Crea una nuova recensione, a partire dai suoi dati. */ 
 	@Transactional
	public Recensione createRecensione(String recensore, String titoloAlbum, String artistaAlbum, String testo, String sunto) {
		Album album = albumService.getAlbumByTitoloAndArtista(titoloAlbum, artistaAlbum);
		if (album == null) {
			logger.info("Review not created, album not found");
			throw new AlbumNotFoundException("Album not found");
		}

		Recensione recensione = recensioniRepository.save(new Recensione(recensore, album.getId(), testo, sunto));
		recensioniEventPublisher.publish(new RecensioneCreatedEvent(
				recensione.getId(), recensore, album.getId(), album.getTitolo(), album.getArtista(), sunto));
		return recensione;
	}

	@Override
	@Transactional
	public boolean deleteRecensione(Long id) {
		if (recensioniRepository.deleteExisting(id) == 0) {
			return false;
		}
		recensioniEventPublisher.publish(new RecensioneDeletedEvent(id));
		return true;
	}

	/* Trova una recensione, dato l'id. */ 
 	public Recensione getRecensione(Long id) {
		Recensione recensione = recensioniRepository.findById(id).orElse(null);
		return recensione;
	}

	/* Trova tutte le recensioni. */ 
	public Collection<Recensione> getRecensioni() {
		Collection<Recensione> recensioni = recensioniRepository.findAll();
		return recensioni;
	}

	/* Trova tutte le recensioni di un album, dato l'id. */ 
	public Collection<Recensione> getRecensioniByIdAlbum(Long idAlbum) { 
		Collection<Recensione> recensioni = recensioniRepository.findByIdAlbum(idAlbum);
		return recensioni;
	}

	/* Trova tutte le recensioni scritte da un recensore. */ 
	public Collection<Recensione> getRecensioniByRecensore(String recensore) {
		Collection<Recensione> recensioni = recensioniRepository.findByRecensore(recensore);
		return recensioni;
	}

}
