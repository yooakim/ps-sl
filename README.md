# ps-sl

PowerShell-funktioner för att interagera med Storstockholms Lokaltrafik (SL) via [Trafiklabs Realtime APIs][api-realtime-link].

Dessa funktioner låter dig söka realtidsinformation om avgångar från hållplatser i hela Stockholmsområdet. Mer information om API:et finns här:

https://www.trafiklab.se/api/our-apis/trafiklab-realtime-apis/

För att kunna använda dessa API:er måste du ange en API-nyckel för **Trafiklab Realtime APIs**. Du kan läsa mer om hur du skaffar en sådan på [Trafiklab.se][trafiklab-link].

[api-realtime-link]: https://www.trafiklab.se/api/our-apis/trafiklab-realtime-apis/
[trafiklab-link]: https://www.trafiklab.se

# Förutsättningar

- [PowerShell 5.1][powershell-wiki] eller senare (Windows 10+), eller [PowerShell 7+][powershell7-link] (Windows, macOS, Linux)
- En API-nyckel för **Trafiklab Realtime APIs** från [trafiklab.se](https://www.trafiklab.se)

[powershell-wiki]: http://en.wikipedia.org/wiki/Windows_PowerShell
[powershell7-link]: https://github.com/PowerShell/PowerShell

# Hur gör man?

Om du vill testa detta, ladda ner filerna och skaffa en API-nyckel. Smidigast är att sedan spara denna API-nyckel i din PowerShell-profil. Från en kommandorad, skriv:

```powershell
PS C:\> notepad $PROFILE
```

Sedan kan du lägga till följande rad i profilen:

```powershell
$apiKey = 'din-api-nyckel-här'
```

Gör man det är denna nyckel alltid tillgänglig men behöver inte sparas i scriptfilen. Glöm inte att ladda om profilen när du gjort detta!

```powershell
PS C:\> . $PROFILE
```

**OBS:** Det nya API:et använder 9-siffriga Rikshållplats-ID (format `740XXXXXX`) istället för de gamla korta SL SiteId-numren. Använd `Get-SLSite` för att slå upp rätt ID.

Nu kan du pröva att söka efter id för en hållplats:

```powershell
PS C:\> Get-SLSite -Key $apiKey -SearchString 'Slussen'

id              : 740020101
name            : Slussen T-bana
area_type       : RIKSHALLPLATS
transport_modes : {METRO, BUS}
stops           : {...}
SiteId          : 740020101
Name            : Slussen T-bana

id              : 740077425
name            : Slussen bussterminal
area_type       : RIKSHALLPLATS
transport_modes : {BUS}
stops           : {...}
SiteId          : 740077425
Name            : Slussen bussterminal
```

`SiteId` och `Name` är bakåtkompatibla alias-egenskaper som gör att pipeline-användning fortsätter fungera.

För att se aktuella avgångar från Slussen T-bana:

```powershell
PS C:\> $result = Get-SLRealTimeDepartures -SiteId 740020101 -Key $apiKey

PS C:\> $result.Departures    # Alla avgångar
PS C:\> $result.Buses         # Bara bussar
PS C:\> $result.Metros        # Bara tunnelbana
PS C:\> $result.Trains        # Bara tåg
PS C:\> $result.Trams         # Bara spårvagn
PS C:\> $result.Ships         # Bara båtar
```

Du kan också hämta avgångar för en specifik tidpunkt:

```powershell
PS C:\> Get-SLRealTimeDepartures -SiteId 740020101 -Key $apiKey -DateTime '2026-03-20T16:30'
```

Pipeline-stöd fungerar - sök och hämta avgångar i ett steg:

```powershell
PS C:\> Get-SLSite -Key $apiKey -SearchString 'Slussen' | Select-Object -First 1 | Get-SLRealTimeDepartures -Key $apiKey
```

# Kontakt

Om du har frågor om detta script, skapa helst ett [issue][issue-link] i det här projektet.

[issue-link]: https://github.com/yooakim/ps-sl/issues

# Historik

	Datum		Version		Kommentar
	==========	=======		============================================================
	2012-08-20	0.1		Skapade koden
	2014-11-06	0.2		Bytte till v3 av Realtids APIet
	2026-03-20	0.3		Migrerat till Trafiklab Realtime APIs (v1)
