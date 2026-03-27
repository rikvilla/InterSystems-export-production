/// Updated at 03/27/2026 11:11:32
Class rv.exportFromProduction
{

/// Do ##class(exportFromProduction).Export("/tmp/exportParams.json")
ClassMethod Export(pConfigFile As %String) As %Status
{
    Set sc = $$$OK

    Try {

        Set tConfig = ##class(%DynamicAbstractObject).%FromJSONFile(pConfigFile, "UTF8")
        If '$IsObject(tConfig) {
            Write /SGR("31;1"), !,"ERROR - Invalid JSON format.", /SGR(0)
            Quit
        }
        
        Set tProjectName = tConfig.exportMetadata.projectName
        Set tProductionName = tConfig.exportMetadata.productionName
        Set tExportFilename = tConfig.exportMetadata.fileName
        Set tProductionClassIncluded = tConfig.exportMetadata.includeProductionClass
        Set tComments = tConfig.exportMetadata.comments
        
        If ((tProjectName = "") || (tProductionName = "") || (tExportFilename = "") || (tProductionClassIncluded = "") || (tComments = "")) {
            Write /SGR("31;1"), !, "ERROR - Some params are missing.", /SGR(0)
            Quit
        }

        // Cannot export settings twice or more.
        If (tConfig.%IsDefined("settings") && tProductionClassIncluded) || (tProductionClassIncluded && tConfig.productionSettings) {
            Write /SGR("31;1"), !, "ERROR - Dulicated settings.", /SGR(0)
            Quit
        }
        
        Write /SGR("34;4"), !,"LOG - Starting export...", /SGR(0)
        Write !,"LOG - Project: "_tProjectName
        Write !,"LOG - Production: "_tProductionName
        Write !,"LOG - Output: "_tExportFilename
        Write !,"LOG - Comments: "_tComments
        Write !

        Write /SGR("34;4"), !,"LOG - Export components list:", /SGR(0)
        
        Kill tContentsList
        
        // Add classes
        If tConfig.%IsDefined("classes")
        {
            Set tIterator = tConfig.classes.%GetIterator()
            While tIterator.%GetNext(.key, .className) {
                If className '= "" {

                    If $ZConvert($Extract(className, *-3, *), "L") '= ".cls" {
                        Set className = className _ ".CLS"
                    } Else {
                        Set tBase = $Extract(className, 1, *-4)
                        Set className = tBase _ ".CLS"
                    }

                    Set tContentsList(className) = ""
                    Write !,"  + "_className
                }
            }
        }
        Else {
            Write !,"LOG - No classes found."
        }

        // Add mac routines
        If tConfig.%IsDefined("routines")
        {  
            Set tIterator = tConfig.routines.%GetIterator()
            While tIterator.%GetNext(.key, .routineName) {
                If routineName '= "" {

                    If $ZConvert($Extract(routineName, *-3, *), "L") '= ".mac" {
                        Set routineName = routineName _ ".MAC"
                    } Else {
                        Set tBase = $Extract(routineName, 1, *-4)
                        Set routineName = tBase _ ".MAC"
                    }

                    Set tContentsList(routineName) = ""
                    Write !,"  + "_routineName
                }
            }
        }
        Else {
            Write !,"LOG - No routines found."
        }

        // Add component settings (.ptd)
        If tConfig.%IsDefined("settings")
        {  
            Set tIterator = tConfig.settings.%GetIterator()
            While tIterator.%GetNext(.key, .settingName) {
                If settingName '= "" {

                    If $ZConvert($Extract(settingName, 1, 9), "L") = "settings:" {
                        Set settingName = $Extract(settingName, 10, *)
                    }

                    If $ZConvert($Extract(settingName, *-3, *), "L") = ".ptd" {
                        Set settingName = $Extract(settingName, 1, *-4)
                    }

                    If settingName '[ "||" {
                        Set fullSettingName = tProductionName_"||"_settingName
                    }

                    Set tObj = ##class(Ens.Config.Production).OpenItemByConfigName(fullSettingName)
                    If $IsObject(tObj) {
                        Set tSC = ##class(Ens.Deployment.Utils).CreatePTDFromItem(.tObj, .tPTDName)
                        If (tSC) && (tPTDName '= "") {
                            Set PTDName = tPTDName_".PTD"
                            Set tContentsList(PTDName) = ""
                        }
                    }

                    Write !,"  + "_PTDName
                }
            }
        }
        Else {
            Write !,"LOG - No settings found."
        }

        // Add production settings
        If tConfig.%IsDefined("productionSettings")
        {
            Set tProduction = ##class(Ens.Config.Production).%OpenId(tProductionName)
            If $IsObject(tProduction) {
                Set tSC = ##class(Ens.Deployment.Utils).CreatePTDFromProduction(tProduction,.tPTDNameProd)
                If tPTDNameProd '= "" {
                    Set PTDNameProd = tPTDNameProd_".PTD"
                    Set tContentsList(PTDNameProd)=""
                }
            }

            Write !,"  + "_PTDNameProd
            
        }
        Else {
            Write !,"LOG - No production settings found."
        }

        // Deployable setting (scheduler)
        If tConfig.%IsDefined("schedules") {
            Set tIterator = tConfig.schedules.%GetIterator()
            While tIterator.%GetNext(.key, .schName) {
                If schName '= "" {

                    If $ZConvert($Extract(schName, *-3, *), "L") '= ".esd" {
                        Set schName = schName _ ".ESD"
                    } Else {
                        Set schName = $Extract(schName, 1, *-4) _ ".ESD"
                    }
                    Set tContentsList(schName) = ""
                    Write !,"  + "_schName
                }
            }
        }
        Else {
            Write !,"LOG - No scheduler found."
        }

        // Lookup Tables
        If tConfig.%IsDefined("lookupTables") {
            Set tIterator = tConfig.lookupTables.%GetIterator()
            While tIterator.%GetNext(.key, .lutName) {
                If lutName '= "" {

                    If $ZConvert($Extract(lutName, *-3, *), "L") '= ".lut" {
                        Set lutName = lutName _ ".LUT"
                    } Else {
                        Set lutName = $Extract(lutName, 1, *-4) _ ".LUT"
                    }

                    Set tContentsList(lutName) = ""
                    Write !,"  + "_lutName
                }
            }
        }
        Else {
            Write !,"LOG - No lookup table found."
        }

        Write /SGR("34;4"), !!,"LOG - Calling Ens.Deployment.Utils.CreateExportPackageFromProjectList...", /SGR(0)

        Set sc = ##class(Ens.Deployment.Utils).CreateExportPackageFromProjectList(
                                                                                    tProjectName,
                                                                                    .tContentsList,
                                                                                    tExportFilename,
                                                                                    tProductionName,
                                                                                    tComments,
                                                                                    tProductionClassIncluded
        )
        
        If $$$ISERR(sc) {
            Write /SGR("31;1"), !,"ERROR - Exception: "_$System.Status.DisplayError(sc), /SGR(0) 
            Quit
        }

        Write /SGR("32;1"), !,"SUCCESS - Export completed successfully.", /SGR(0)
        Write !,"LOG - File: "_tExportFilename
        
    } Catch ex {
        Set sc = ex.AsStatus()
        Write /SGR("31;1"), !,"ERROR - Exception: "_ex.DisplayString(), /SGR(0)
    }

    W ! 
    Quit sc
}

}
