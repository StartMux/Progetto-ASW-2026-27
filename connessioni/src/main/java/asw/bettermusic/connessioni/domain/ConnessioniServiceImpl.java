package asw.bettermusic.connessioni.domain;

import asw.bettermusic.common.events.ConnessioneCreatedEvent;
import asw.bettermusic.common.events.ConnessioneDeletedEvent;
import asw.bettermusic.connessioni.connessionieventproducer.ConnessioniEventKafkaProducer;

import org.springframework.stereotype.Service;
import org.springframework.beans.factory.annotation.Autowired;

import java.util.*;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ConnessioniServiceImpl implements ConnessioniService {

	@Autowired
	private ConnessioniRepository connessioniRepository;

	@Autowired
	private ConnessioniEventKafkaProducer connessioniEventProducer;


	@Transactional
	public Connessione createConnessione(String utente, String seguito, String ruolo) {
		Connessione connessione = getConnessione(utente, seguito, ruolo);
		if (connessione != null) {
			return connessione;
		}
		connessione = new Connessione(utente, seguito, ruolo);
		connessione = connessioniRepository.save(connessione);

		ConnessioneCreatedEvent event = new ConnessioneCreatedEvent(
				connessione.getId(), utente, seguito, ruolo);
		connessioniEventProducer.publishCreated(event);

		return connessione;
	}

	/* Trova una connessione, dato l'id. */
	public Connessione getConnessione(Long id) {
		if (id == null) {
			return null;
		}
		Connessione connessione = connessioniRepository.findById(id).orElse(null);
		return connessione;
	}

	/* Trova una connessione, dati utente, seguito e ruolo. */
	public Connessione getConnessione(String utente, String seguito, String ruolo) {
		Connessione connessione = connessioniRepository.findByUtenteAndSeguitoAndRuolo(utente, seguito, ruolo);
		return connessione;
	}

	/* Trova tutte le connessioni. */
	public Collection<Connessione> getConnessioni() {
		Collection<Connessione> connessioni = connessioniRepository.findAll();
		return connessioni;
	}

	/* Trova tutte le connessioni di un utente. */
	public Collection<Connessione> getConnessioniByUtente(String utente) {
		Collection<Connessione> connessioni = connessioniRepository.findByUtente(utente);
		return connessioni;
	}

	/* Trova tutte le connessioni con un certo ruolo. */
	public Collection<Connessione> getConnessioniByRuolo(String ruolo) {
		Collection<Connessione> connessioni = connessioniRepository.findByRuolo(ruolo);
		return connessioni;
	}

	/* Trova tutte le connessioni di un utente con un certo ruolo. */
	public Collection<Connessione> getConnessioniByUtenteAndRuolo(String utente, String ruolo) {
		Collection<Connessione> connessioni = connessioniRepository.findByUtenteAndRuolo(utente, ruolo);
		return connessioni;
	}

	/* Cancella una connessione, dati utente, seguito e ruolo. */
	@Transactional
	public Connessione deleteConnessione(String utente, String seguito, String ruolo) {
		Connessione connessione = connessioniRepository.findForDeletion(utente, seguito, ruolo);
		if (connessione != null) {
			connessioniRepository.delete(connessione);

			ConnessioneDeletedEvent event = new ConnessioneDeletedEvent(
					connessione.getId(), utente, seguito, ruolo);
			connessioniEventProducer.publishDeleted(event);
		}
		return connessione;
	}

}
