BeforeAll {
    . $PSScriptRoot/PSSL.ps1
}

Describe 'Get-SLRealTimeDepartures' {

    BeforeAll {
        $mockResponse = [PSCustomObject]@{
            timestamp  = '2026-03-20T16:30:00'
            departures = @(
                [PSCustomObject]@{ scheduled = '2026-03-20T16:32:00'; route = [PSCustomObject]@{ transport_mode = 'BUS'; designation = '3'; direction = 'Karolinska sjukhuset' } }
                [PSCustomObject]@{ scheduled = '2026-03-20T16:33:00'; route = [PSCustomObject]@{ transport_mode = 'METRO'; designation = '18'; direction = 'Farsta strand' } }
                [PSCustomObject]@{ scheduled = '2026-03-20T16:35:00'; route = [PSCustomObject]@{ transport_mode = 'METRO'; designation = '19'; direction = 'Hagsätra' } }
                [PSCustomObject]@{ scheduled = '2026-03-20T16:40:00'; route = [PSCustomObject]@{ transport_mode = 'TRAM'; designation = '25'; direction = 'Saltsjöbaden' } }
                [PSCustomObject]@{ scheduled = '2026-03-20T16:45:00'; route = [PSCustomObject]@{ transport_mode = 'BOAT'; designation = '51'; direction = 'Djurgården' } }
                [PSCustomObject]@{ scheduled = '2026-03-20T16:50:00'; route = [PSCustomObject]@{ transport_mode = 'TRAIN'; designation = '41'; direction = 'Märsta' } }
            )
        }
    }

    Context 'URL construction' {

        It 'builds correct URL for current departures' {
            Mock Invoke-RestMethod { $mockResponse } -Verifiable -ParameterFilter {
                $Uri -eq 'https://realtime-api.trafiklab.se/v1/departures/740020101?key=test-key'
            }

            Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key' | Out-Null

            Should -InvokeVerifiable
        }

        It 'builds correct URL with DateTime parameter' {
            Mock Invoke-RestMethod { $mockResponse } -Verifiable -ParameterFilter {
                $Uri -eq 'https://realtime-api.trafiklab.se/v1/departures/740020101/2026-03-20T16:30?key=test-key'
            }

            Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key' -DateTime '2026-03-20T16:30' | Out-Null

            Should -InvokeVerifiable
        }
    }

    Context 'response grouping' {

        BeforeEach {
            Mock Invoke-RestMethod { $mockResponse }
        }

        It 'returns all departures in the Departures property' {
            $result = Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key'
            $result.Departures | Should -HaveCount 6
        }

        It 'returns the API timestamp' {
            $result = Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key'
            $result.Timestamp | Should -Be '2026-03-20T16:30:00'
        }

        It 'groups buses correctly' {
            $result = Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key'
            $result.Buses | Should -HaveCount 1
            $result.Buses[0].route.transport_mode | Should -Be 'BUS'
        }

        It 'groups metros correctly' {
            $result = Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key'
            $result.Metros | Should -HaveCount 2
        }

        It 'groups trams correctly' {
            $result = Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key'
            $result.Trams | Should -HaveCount 1
        }

        It 'groups ships correctly' {
            $result = Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key'
            $result.Ships | Should -HaveCount 1
            $result.Ships[0].route.transport_mode | Should -Be 'BOAT'
        }

        It 'groups trains correctly' {
            $result = Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key'
            $result.Trains | Should -HaveCount 1
        }
    }

    Context 'empty response' {

        It 'returns empty arrays when there are no departures' {
            Mock Invoke-RestMethod {
                [PSCustomObject]@{ timestamp = '2026-03-20T03:00:00'; departures = @() }
            }

            $result = Get-SLRealTimeDepartures -SiteId 740020101 -Key 'test-key'
            $result.Departures | Should -HaveCount 0
            $result.Buses | Should -HaveCount 0
            $result.Metros | Should -HaveCount 0
        }
    }

    Context 'pipeline input' {

        BeforeEach {
            Mock Invoke-RestMethod { $mockResponse }
        }

        It 'accepts SiteId from pipeline by property name' {
            $input = [PSCustomObject]@{ SiteId = '740020101' }
            $result = $input | Get-SLRealTimeDepartures -Key 'test-key'
            $result.Departures | Should -HaveCount 6
        }

        It 'accepts ID from pipeline by property name' {
            $input = [PSCustomObject]@{ ID = '740020101' }
            $result = $input | Get-SLRealTimeDepartures -Key 'test-key'
            $result.Departures | Should -HaveCount 6
        }
    }
}

Describe 'Get-SLSite' {

    BeforeAll {
        $mockResponse = [PSCustomObject]@{
            timestamp   = '2026-03-20T16:30:00'
            stop_groups = @(
                [PSCustomObject]@{
                    id                        = '740020101'
                    name                      = 'Slussen T-bana'
                    area_type                 = 'RIKSHALLPLATS'
                    average_daily_stop_times  = 2677.68
                    transport_modes           = @('METRO', 'BUS')
                    stops                     = @(
                        [PSCustomObject]@{ id = '9904'; name = 'Slussen'; lat = 59.319778; lon = 18.074088 }
                        [PSCustomObject]@{ id = '9823'; name = 'Slussen'; lat = 59.319534; lon = 18.071617 }
                    )
                }
                [PSCustomObject]@{
                    id                        = '740077425'
                    name                      = 'Slussen bussterminal'
                    area_type                 = 'RIKSHALLPLATS'
                    average_daily_stop_times  = 1762.75
                    transport_modes           = @('BUS')
                    stops                     = @(
                        [PSCustomObject]@{ id = '12235'; name = 'Slussen'; lat = 59.31855; lon = 18.08087 }
                    )
                }
            )
        }
    }

    Context 'URL construction' {

        It 'builds correct URL with search string' {
            Mock Invoke-RestMethod { $mockResponse } -Verifiable -ParameterFilter {
                $Uri -eq 'https://realtime-api.trafiklab.se/v1/stops/name/Slussen?key=test-key'
            }

            Get-SLSite -Key 'test-key' -SearchString 'Slussen' | Out-Null

            Should -InvokeVerifiable
        }

        It 'URL-encodes Swedish characters' {
            Mock Invoke-RestMethod { $mockResponse } -Verifiable -ParameterFilter {
                $Uri -eq "https://realtime-api.trafiklab.se/v1/stops/name/Roslags%20N%C3%A4sby?key=test-key"
            }

            Get-SLSite -Key 'test-key' -SearchString 'Roslags Näsby' | Out-Null

            Should -InvokeVerifiable
        }
    }

    Context 'response properties' {

        BeforeEach {
            Mock Invoke-RestMethod { $mockResponse }
        }

        It 'returns stop groups with correct count' {
            $results = @(Get-SLSite -Key 'test-key' -SearchString 'Slussen')
            $results | Should -HaveCount 2
        }

        It 'returns native properties from API' {
            $results = @(Get-SLSite -Key 'test-key' -SearchString 'Slussen')
            $results[0].id | Should -Be '740020101'
            $results[0].name | Should -Be 'Slussen T-bana'
            $results[0].area_type | Should -Be 'RIKSHALLPLATS'
            $results[0].transport_modes | Should -Contain 'METRO'
        }

        It 'includes nested stops with coordinates' {
            $results = @(Get-SLSite -Key 'test-key' -SearchString 'Slussen')
            $results[0].stops | Should -HaveCount 2
            $results[0].stops[0].lat | Should -Be 59.319778
            $results[0].stops[0].lon | Should -Be 18.074088
        }

        It 'adds backward-compatible SiteId alias' {
            $results = @(Get-SLSite -Key 'test-key' -SearchString 'Slussen')
            $results[0].SiteId | Should -Be '740020101'
        }

        It 'adds backward-compatible Name alias' {
            $results = @(Get-SLSite -Key 'test-key' -SearchString 'Slussen')
            $results[0].Name | Should -Be 'Slussen T-bana'
        }
    }

    Context 'validation' {

        It 'rejects search strings shorter than 3 characters' {
            Mock Invoke-RestMethod { $mockResponse }
            { Get-SLSite -Key 'test-key' -SearchString 'ab' } | Should -Throw
        }
    }

    Context 'pipeline to Get-SLRealTimeDepartures' {

        It 'pipes stop results into departures lookup' {
            $departureResponse = [PSCustomObject]@{
                timestamp  = '2026-03-20T16:30:00'
                departures = @(
                    [PSCustomObject]@{ scheduled = '2026-03-20T16:32:00'; route = [PSCustomObject]@{ transport_mode = 'BUS'; designation = '3' } }
                )
            }

            Mock Invoke-RestMethod { $mockResponse } -ParameterFilter { $Uri -like '*/stops/name/*' }
            Mock Invoke-RestMethod { $departureResponse } -ParameterFilter { $Uri -like '*/departures/*' }

            $result = Get-SLSite -Key 'test-key' -SearchString 'Slussen' |
                Select-Object -First 1 |
                Get-SLRealTimeDepartures -Key 'test-key'

            $result.Buses | Should -HaveCount 1
        }
    }
}
