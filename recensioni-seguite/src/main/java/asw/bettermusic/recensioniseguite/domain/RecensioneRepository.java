package asw.bettermusic.recensioniseguite.domain;

import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.CrudRepository;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface RecensioneRepository extends CrudRepository<Recensione, Long> {
    @Query("""
            select r from Recensione r
            where exists (
                select c.id from Connessione c where c.utente = :utente and (
                    (c.ruolo = 'RECENSORE' and c.seguito = r.recensore)
                    or exists (
                        select a.id from Album a where a.id = r.albumId and (
                            (c.ruolo = 'ARTISTA' and c.seguito = a.artista) or
                            (c.ruolo = 'GENERE' and c.seguito member of a.generi)
                        )
                    )
                )
            ) order by r.id
            """)
    List<Recensione> findSeguite(@Param("utente") String utente);
}
