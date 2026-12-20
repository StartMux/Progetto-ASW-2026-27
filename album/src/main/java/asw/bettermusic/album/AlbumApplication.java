package asw.bettermusic.album;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import asw.bettermusic.eventoutbox.KafkaOutbox;
import org.springframework.context.annotation.Import;

@SpringBootApplication
@Import(KafkaOutbox.class)
public class AlbumApplication {

	public static void main(String[] args) {
		SpringApplication.run(AlbumApplication.class, args);
	}
}
