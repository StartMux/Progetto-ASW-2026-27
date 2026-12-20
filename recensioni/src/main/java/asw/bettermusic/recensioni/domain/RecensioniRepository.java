package asw.bettermusic.recensioni.domain;

import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.CrudRepository;
import org.springframework.data.repository.query.Param;

import java.util.*;

public interface RecensioniRepository extends CrudRepository<Recensione, Long> {

	Collection<Recensione> findAll();

	Collection<Recensione> findByRecensore(String recensore);

	Collection<Recensione> findByIdAlbum(Long idAlbum);

	@Modifying
	@Query("delete from Recensione r where r.id = :id")
	int deleteExisting(@Param("id") Long id);
}
