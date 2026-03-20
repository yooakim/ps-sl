<#

    PowerShell-funktioner for att anropa Trafiklabs Realtime APIs for realtidsinformation om
    Storstockholms Lokaltrafik (SL).

    https://www.trafiklab.se/api/our-apis/trafiklab-realtime-apis/

    Uppdaterat till de nya APIerna 2014-11-06
    Uppdaterat till de nya APIerna 2018-03-11
    Migrerat till Trafiklab Realtime APIs (v1) 2026-03-20

#>
function Get-SLRealTimeDepartures {

    <#
.SYNOPSIS
    Hamta avgangar i nartid for en specifik hallplats

.DESCRIPTION
    Anvands for att hamta avgangar fran en specifik hallplats. Returnerar avgangar for alla trafikslag
    (tunnelbana, buss, tag, sparvagn, bat).

    Anropar Trafiklab Realtime APIs: GET /departures/{stopId}

    Det nya APIet anvander 9-siffriga Rikshallplats-ID (format 740XXXXXX).
    Anvand Get-SLSite for att soka fram ratt ID.

.PARAMETER SiteId
    Unikt 9-siffrigt Rikshallplats-ID for den hallplats som aktuella avgangar skall hamtas for,
    t.ex. 740020101 for Slussen T-bana. Detta id fas fran Get-SLSite.

.PARAMETER Key
    En giltig API-nyckel for Trafiklab Realtime APIs.

    Las mer om hur man far en API-nyckel pa https://www.trafiklab.se

.PARAMETER DateTime
    Valfritt. Hamta avgangar fran en specifik tidpunkt (ISO 8601-format).
    Om denna parameter utelamnas hamtas aktuella avgangar.

.EXAMPLE
    (Get-SLRealTimeDepartures -SiteId 740020101 -Key '<DIN_API_NYCKEL>').Buses

    Hamtar ut aktuella bussavgangar fran Slussen T-bana (id=740020101)

.EXAMPLE
    (Get-SLRealTimeDepartures -SiteId 740020101 -Key '<DIN_API_NYCKEL>').Metros

    Hamtar ut aktuella tunnelbaneavgangar fran Slussen T-bana (id=740020101)

.EXAMPLE
    (Get-SLRealTimeDepartures -SiteId 740020101 -Key '<DIN_API_NYCKEL>').Departures

    Hamtar alla avgangar oavsett trafikslag fran Slussen T-bana (id=740020101)

.EXAMPLE
    Get-SLRealTimeDepartures -SiteId 740020101 -Key '<DIN_API_NYCKEL>' -DateTime '2026-03-20T16:30'

    Hamtar avgangar fran Slussen T-bana vid en specifik tidpunkt

.NOTES
    Mer information om APIet finns har: https://www.trafiklab.se/api/our-apis/trafiklab-realtime-apis/

#>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('ID', 'StopId')]
        [string]$SiteId,
        [Parameter(Mandatory = $true)]
        [Alias('apikey')]
        [string]$Key,
        [Parameter(Mandatory = $false)]
        [datetime]$DateTime
    )

    process {
        $base = "https://realtime-api.trafiklab.se/v1/departures/$SiteId"
        if ($DateTime) {
            $base += "/$($DateTime.ToString('yyyy-MM-ddTHH:mm'))"
        }
        $uri = "${base}?key=$Key"

        $response = Invoke-RestMethod $uri
        $departures = $response.departures

        [PSCustomObject]@{
            Timestamp  = $response.timestamp
            Departures = $departures
            Metros     = @($departures | Where-Object { $_.route.transport_mode -eq 'METRO' })
            Buses      = @($departures | Where-Object { $_.route.transport_mode -eq 'BUS' })
            Trains     = @($departures | Where-Object { $_.route.transport_mode -eq 'TRAIN' })
            Trams      = @($departures | Where-Object { $_.route.transport_mode -eq 'TRAM' })
            Ships      = @($departures | Where-Object { $_.route.transport_mode -eq 'BOAT' })
        }
    }

}

function Get-SLSite {
    <#
.SYNOPSIS
    Sok efter hallplatser genom att skicka in delar av platsens namn.

.DESCRIPTION
    Med denna funktion kan du fa information om en hallplats genom att soka pa namn.
    Returnerar matchande hallplatser med id, namn, trafikslag och underliggande hallplatser.

    Anropar Trafiklab Realtime APIs: GET /stops/name/{searchValue}

    Det nya APIet anvander 9-siffriga Rikshallplats-ID (format 740XXXXXX).

.PARAMETER Key
    Din API-nyckel for Trafiklab Realtime APIs.

.PARAMETER SearchString
    Sokstrang (minst 3 tecken).

.EXAMPLE
    Get-SLSite -Key '<DIN_API_NYCKEL>' -SearchString 'Slussen'

    id               : 740020101
    name             : Slussen T-bana
    area_type        : RIKSHALLPLATS
    transport_modes  : {METRO, BUS}
    stops            : {...}
    SiteId           : 740020101
    Name             : Slussen T-bana

.EXAMPLE
    Get-SLSite -Key '<DIN_API_NYCKEL>' -SearchString 'Roslags Nasby'

    id               : 740000740
    name             : Roslags Nasby station
    area_type        : RIKSHALLPLATS
    transport_modes  : {TRAM, BUS}
    stops            : {...}
    SiteId           : 740000740
    Name             : Roslags Nasby station

.NOTES
    Det kravs en API-nyckel for att anvanda Trafiklabs APIer.
    Skaffa en egen nyckel pa https://www.trafiklab.se

#>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Key,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [ValidateLength(3, 256)]
        [string]$SearchString
    )

    process {
        $encoded = [System.Uri]::EscapeDataString($SearchString)
        $uri = "https://realtime-api.trafiklab.se/v1/stops/name/${encoded}?key=$Key"
        Write-Verbose $uri
        $response = Invoke-RestMethod $uri

        $response.stop_groups | ForEach-Object {
            $_ | Add-Member -NotePropertyName 'SiteId' -NotePropertyValue $_.id -Force -PassThru |
                 Add-Member -NotePropertyName 'Name'   -NotePropertyValue $_.name -Force -PassThru
        }
    }
}
