package asw.bettermusic.recensioni.domain;

import lombok.*;

import java.util.*;
import jakarta.persistence.*;

/* Un album. */
@Entity
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Album {

	/* id dell'album */
	@Id
	private Long id;
	/* titolo dell'album */
	private String titolo;
	/* artista dell'album */
	private String artista;
	/* generi dell'album */
	@ElementCollection(fetch = FetchType.EAGER)
	@CollectionTable(name = "album_generi", joinColumns = @JoinColumn(name = "album_id"))
	@Column(name = "genere")
	private Set<String> generi = new HashSet<>();

}
