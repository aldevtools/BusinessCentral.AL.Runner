// A host without public base addresses (every run of the runner binary: the settings come only from a corpus job's `server_settings`)
// keeps the answers of main for every GetUrl shape the https cells serve on a tier that sets them. One test per shape; each fails with
// the text it read when it differs from main's, and Api_Company is refused (the company id of the Api form is not pinned).
codeunit 50110 "NG Tests"
{
    Subtype = Test;

    local procedure Show(Url: Text; Expected: Text)
    begin
        if Url <> Expected then
            Error('url=%1', Url);
    end;

    [Test]
    procedure Web_NoArgument()
    begin
        Show(GetUrl(ClientType::Web), 'http://localhost:8080/BC');
    end;

    [Test]
    procedure Default_NoArgument()
    begin
        Show(GetUrl(ClientType::Default), 'dynamicsnav://localhost:7085/BC//');
    end;

    [Test]
    procedure Windows_CompanyAndPage()
    begin
        Show(GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21), 'dynamicsnav://localhost:7085/BC/My%20Company/runpage?page=21');
    end;

    [Test]
    procedure Current_NoArgument()
    begin
        Show(GetUrl(ClientType::Current), 'http://localhost:8080/BC');
    end;

    [Test]
    procedure Soap_Company()
    begin
        Show(GetUrl(ClientType::SOAP, 'My Company'), 'http://localhost:7047/BC/WS/My%20Company/Services');
    end;

    [Test]
    procedure ODataV4_Company()
    begin
        Show(GetUrl(ClientType::ODataV4, 'My Company'), 'http://localhost:7048/BC/ODataV4/Company(''My%20Company'')');
    end;

    [Test]
    procedure Api_NoArgument()
    begin
        Show(GetUrl(ClientType::Api), 'http://localhost:7048/BC/api/');
    end;

    [Test]
    procedure Api_Company()
    begin
        Show(GetUrl(ClientType::Api, 'My Company'), 'x');
    end;

    [Test]
    procedure Tablet_NoArgument()
    begin
        Show(GetUrl(ClientType::Tablet), 'ms-dynamicsnav://localhost:8080/BC');
    end;

    [Test]
    procedure Web_ReportWithCompany()
    begin
        Show(GetUrl(ClientType::Web, 'My Company', ObjectType::Report, 6), 'http://localhost:8080/BC/?company=My%20Company&report=6');
    end;
}
