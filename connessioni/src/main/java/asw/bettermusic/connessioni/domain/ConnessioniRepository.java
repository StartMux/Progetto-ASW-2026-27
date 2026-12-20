package asw.bettermusic.connessioni.domain;

import org.springframework.data.repository.CrudRepository;

import java.util.*;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ConnessioniRepository extends CrudRepository<Connessione, Long> {

	Collection<Connessione> findAll();

	Collection<Connessione> findByUtente(String utente);

	Collection<Connessione> findByRuolo(String ruolo);

	Collection<Connessione> findByUtenteAndRuolo(String utente, String ruolo);

	Connessione findByUtenteAndSeguitoAndRuolo(String utente, String seguito, String ruolo);

	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("select c from Connessione c where c.utente = :u and c.seguito = :s and c.ruolo = :r")
	Connessione findForDeletion(@Param("u") String utente, @Param("s") String seguito, @Param("r") String ruolo);
}
