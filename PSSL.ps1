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

.PARAMETER SiteId
    Unikt identifikationsnummer for den hallplats som aktuella avgangar skall hamtas for,
    t.ex. 9192 for Slussen. Detta id fas fran Get-SLSite.

.PARAMETER Key
    En giltig API-nyckel for Trafiklab Realtime APIs.

    Las mer om hur man far en API-nyckel pa https://www.trafiklab.se

.PARAMETER DateTime
    Valfritt. Hamta avgangar fran en specifik tidpunkt (ISO 8601-format).
    Om denna parameter utelamnas hamtas aktuella avgangar.

.EXAMPLE
    (Get-SLRealTimeDepartures -SiteId 9192 -Key '<DIN_API_NYCKEL>').Buses

    Hamtar ut aktuella bussavgangar fran Slussen (id=9192)

.EXAMPLE
    (Get-SLRealTimeDepartures -SiteId 9192 -Key '<DIN_API_NYCKEL>').Metros

    Hamtar ut aktuella tunnelbaneavgangar fran Slussen (id=9192)

.EXAMPLE
    (Get-SLRealTimeDepartures -SiteId 9192 -Key '<DIN_API_NYCKEL>').Departures

    Hamtar alla avgangar oavsett trafikslag fran Slussen (id=9192)

.EXAMPLE
    Get-SLRealTimeDepartures -SiteId 9192 -Key '<DIN_API_NYCKEL>' -DateTime '2026-03-20T16:30'

    Hamtar avgangar fran Slussen vid en specifik tidpunkt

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
            Ships      = @($departures | Where-Object { $_.route.transport_mode -eq 'SHIP' })
        }
    }

}

function Get-SLSite {
    <#
.SYNOPSIS
    Sok efter hallplatser genom att skicka in delar av platsens namn.

.DESCRIPTION
    Med denna funktion kan du fa information om en hallplats genom att soka pa namn.
    Returnerar matchande hallplatser med id, namn och koordinater.

    Anropar Trafiklab Realtime APIs: GET /stops/name/{searchValue}

.PARAMETER Key
    Din API-nyckel for Trafiklab Realtime APIs.

.PARAMETER SearchString
    Sokstrang (minst 3 tecken).

.EXAMPLE
    Get-SLSite -Key '<DIN_API_NYCKEL>' -SearchString 'Roslags Nasby'

    name   : Roslags Nasby (Taby)
    id     : 9633
    lat    : 59.435714
    lon    : 18.057450
    SiteId : 9633
    Name   : Roslags Nasby (Taby)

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

        $response.stopGroups | ForEach-Object {
            $_ | Add-Member -NotePropertyName 'SiteId' -NotePropertyValue $_.id -Force -PassThru |
                 Add-Member -NotePropertyName 'Name'   -NotePropertyValue $_.name -Force -PassThru
        }
    }
}
