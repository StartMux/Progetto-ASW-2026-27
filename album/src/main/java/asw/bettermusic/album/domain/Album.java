package asw.bettermusic.album.domain;

import jakarta.persistence.*;
import lombok.*;

import java.util.*;

@Entity
@Table(uniqueConstraints = {
		@UniqueConstraint(name = "UniqueTitoloArtista", columnNames = { "titolo", "artista" })
})
@Data
@NoArgsConstructor
@EqualsAndHashCode(onlyExplicitlyIncluded = true)
public class Album implements Comparable<Album> {

	@Id
	@GeneratedValue
	@EqualsAndHashCode.Include
	private Long id;

	private String titolo;

	private String artista;

	// generi dell'album definiti come Set di stringhe
	@ElementCollection(fetch = FetchType.EAGER)
	@CollectionTable(name = "album_generi", joinColumns = @JoinColumn(name = "album_id"))
	@Column(name = "genere")
	private Set<String> generi = new HashSet<>();

	public Album(String titolo, String artista, Set<String> generi) {
		this();
		this.titolo = titolo;
		this.artista = artista;
		this.generi = generi != null ? generi : new HashSet<>();
	}

	@Override
	public int compareTo(Album other) {
		return this.id.compareTo(other.id);
	}
}
