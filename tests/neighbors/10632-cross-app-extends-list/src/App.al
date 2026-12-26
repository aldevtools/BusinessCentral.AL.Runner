// Families of interfaces with a list of bases that span this app and "XL Dep". The object names start with the family:
// Flist = a list declared in the other app, Fchain = a chain there, One/Two over = local interfaces above, Fdef = a root of the
// other app with a default member, Own = a default member of the local list, CuH/CuF/EnH/EnF = codeunit or enum of this app (H) or
// the other app (F) that implements. Kept: main runs these too. Refused: no corpus test measures these, main and head refuse.
interface "XL ListFF X" extends "XL ListFF A", "XL ListFF B"
{
    procedure x(): Text;
}

codeunit 50301 "XL ListFF I" implements "XL ListFF X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL ListFH L"
{
    procedure l(): Text;
}

interface "XL ListFH X" extends "XL ListFH A", "XL ListFH L"
{
    procedure x(): Text;
}

codeunit 50302 "XL ListFH I" implements "XL ListFH X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL ListFFF X" extends "XL ListFFF A", "XL ListFFF B", "XL ListFFF C"
{
    procedure x(): Text;
}

codeunit 50303 "XL ListFFF I" implements "XL ListFFF X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;

    procedure c(): Text
    begin
        exit('I.c');
    end;
}

interface "XL ListFHEnumH L"
{
    procedure l(): Text;
}

interface "XL ListFHEnumH X" extends "XL ListFHEnumH A", "XL ListFHEnumH L"
{
    procedure x(): Text;
}

codeunit 50304 "XL ListFHEnumH J" implements "XL ListFHEnumH X"
{
    procedure x(): Text
    begin
        exit('J.x');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;

    procedure l(): Text
    begin
        exit('J.l');
    end;
}

enum 50305 "XL ListFHEnumH E" implements "XL ListFHEnumH X"
{
    Extensible = false;

    value(0; Plain)
    {
        Implementation = "XL ListFHEnumH X" = "XL ListFHEnumH J";
    }
}

interface "XL OneOverList L"
{
    procedure l(): Text;
}

interface "XL OneOverList X" extends "XL OneOverList A", "XL OneOverList L"
{
    procedure x(): Text;
}

interface "XL OneOverList Y" extends "XL OneOverList X"
{
    procedure y(): Text;
}

codeunit 50306 "XL OneOverList I" implements "XL OneOverList Y"
{
    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL ListOverHomelist L"
{
    procedure l(): Text;
}

interface "XL ListOverHomelist M"
{
    procedure m(): Text;
}

interface "XL ListOverHomelist K" extends "XL ListOverHomelist L", "XL ListOverHomelist M"
{
    procedure k(): Text;
}

interface "XL ListOverHomelist X" extends "XL ListOverHomelist A", "XL ListOverHomelist K"
{
    procedure x(): Text;
}

codeunit 50307 "XL ListOverHomelist I" implements "XL ListOverHomelist X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure k(): Text
    begin
        exit('I.k');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;

    procedure m(): Text
    begin
        exit('I.m');
    end;
}

interface "XL OneOverFrootBeside L"
{
    procedure l(): Text;
}

interface "XL OneOverFrootBeside X" extends "XL OneOverFrootBeside A", "XL OneOverFrootBeside L"
{
    procedure x(): Text;
}

interface "XL OneOverFrootBeside Z" extends "XL OneOverFrootBeside A"
{
    procedure z(): Text;
}

codeunit 50308 "XL OneOverFrootBeside I" implements "XL OneOverFrootBeside X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

codeunit 50309 "XL OneOverFrootBeside J" implements "XL OneOverFrootBeside Z"
{
    procedure z(): Text
    begin
        exit('J.z');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;
}

interface "XL HdiamondDirect Y" extends "XL HdiamondDirect A"
{
    procedure y(): Text;
}

interface "XL HdiamondDirect X" extends "XL HdiamondDirect Y", "XL HdiamondDirect A"
{
    procedure x(): Text;
}

codeunit 50310 "XL HdiamondDirect I" implements "XL HdiamondDirect X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;
}

codeunit 50311 "XL FlistCuH I" implements "XL FlistCuH FL"
{
    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

codeunit 50312 "XL FchainCuH I" implements "XL FchainCuH FC"
{
    procedure fc(): Text
    begin
        exit('I.fc');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

codeunit 50313 "XL Fchain2 I" implements "XL Fchain2 FD"
{
    procedure fd(): Text
    begin
        exit('I.fd');
    end;

    procedure fc(): Text
    begin
        exit('I.fc');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL OneOverFlist Y" extends "XL OneOverFlist FL"
{
    procedure y(): Text;
}

codeunit 50314 "XL OneOverFlist I" implements "XL OneOverFlist Y"
{
    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL OneOverFchain Y" extends "XL OneOverFchain FC"
{
    procedure y(): Text;
}

codeunit 50315 "XL OneOverFchain I" implements "XL OneOverFchain Y"
{
    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure fc(): Text
    begin
        exit('I.fc');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL TwoOverFlist Y" extends "XL TwoOverFlist FL"
{
    procedure y(): Text;
}

interface "XL TwoOverFlist Z" extends "XL TwoOverFlist Y"
{
    procedure z(): Text;
}

codeunit 50316 "XL TwoOverFlist I" implements "XL TwoOverFlist Z"
{
    procedure z(): Text
    begin
        exit('I.z');
    end;

    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL ListOverOneOverFlist L"
{
    procedure l(): Text;
}

interface "XL ListOverOneOverFlist Y" extends "XL ListOverOneOverFlist FL"
{
    procedure y(): Text;
}

interface "XL ListOverOneOverFlist X" extends "XL ListOverOneOverFlist Y", "XL ListOverOneOverFlist L"
{
    procedure x(): Text;
}

codeunit 50317 "XL ListOverOneOverFlist I" implements "XL ListOverOneOverFlist X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

codeunit 50318 "XL FlistsShareRoot I" implements "XL FlistsShareRoot FL"
{
    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

codeunit 50319 "XL FlistsShareRoot J" implements "XL FlistsShareRoot FM"
{
    procedure fm(): Text
    begin
        exit('J.fm');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;

    procedure c(): Text
    begin
        exit('J.c');
    end;
}

interface "XL FlistBesideHlist X" extends "XL FlistBesideHlist A", "XL FlistBesideHlist B"
{
    procedure x(): Text;
}

codeunit 50320 "XL FlistBesideHlist I" implements "XL FlistBesideHlist X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

codeunit 50321 "XL FlistBesideHlist J" implements "XL FlistBesideHlist FL"
{
    procedure fl(): Text
    begin
        exit('J.fl');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;

    procedure b(): Text
    begin
        exit('J.b');
    end;
}

interface "XL FdefOmit L"
{
    procedure l(): Text;
}

interface "XL FdefOmit X" extends "XL FdefOmit D", "XL FdefOmit L"
{
    procedure x(): Text;
}

codeunit 50322 "XL FdefOmit I" implements "XL FdefOmit X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure req(): Text
    begin
        exit('I.req');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL FdefOver L"
{
    procedure l(): Text;
}

interface "XL FdefOver X" extends "XL FdefOver D", "XL FdefOver L"
{
    procedure x(): Text;
}

codeunit 50323 "XL FdefOver I" implements "XL FdefOver X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure req(): Text
    begin
        exit('I.req');
    end;

    procedure def(): Text
    begin
        exit('I.def');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL FdefOneOverListOmit L"
{
    procedure l(): Text;
}

interface "XL FdefOneOverListOmit X" extends "XL FdefOneOverListOmit D", "XL FdefOneOverListOmit L"
{
    procedure x(): Text;
}

interface "XL FdefOneOverListOmit Y" extends "XL FdefOneOverListOmit X"
{
    procedure y(): Text;
}

codeunit 50324 "XL FdefOneOverListOmit I" implements "XL FdefOneOverListOmit Y"
{
    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure req(): Text
    begin
        exit('I.req');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL Fdef2 X" extends "XL Fdef2 D", "XL Fdef2 E2"
{
    procedure x(): Text;
}

codeunit 50325 "XL Fdef2 I" implements "XL Fdef2 X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure req(): Text
    begin
        exit('I.req');
    end;

    procedure e2req(): Text
    begin
        exit('I.e2req');
    end;
}

interface "XL OwnOmit L"
{
    procedure l(): Text;
}

interface "XL OwnOmit X" extends "XL OwnOmit A", "XL OwnOmit L"
{
    procedure x(): Text;
    procedure own(): Text
    begin
        exit('default own');
    end;
}

codeunit 50326 "XL OwnOmit I" implements "XL OwnOmit X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL OwnOver L"
{
    procedure l(): Text;
}

interface "XL OwnOver X" extends "XL OwnOver A", "XL OwnOver L"
{
    procedure x(): Text;
    procedure own(): Text
    begin
        exit('default own');
    end;
}

codeunit 50327 "XL OwnOver I" implements "XL OwnOver X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure own(): Text
    begin
        exit('I.own');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL OwnBelowOver L"
{
    procedure l(): Text;
}

interface "XL OwnBelowOver X" extends "XL OwnBelowOver A", "XL OwnBelowOver L"
{
    procedure x(): Text;
    procedure own(): Text
    begin
        exit('default own');
    end;
}

interface "XL OwnBelowOver Y" extends "XL OwnBelowOver X"
{
    procedure y(): Text;
}

codeunit 50328 "XL OwnBelowOver I" implements "XL OwnBelowOver Y"
{
    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure own(): Text
    begin
        exit('I.own');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL OwnCallsHrootOmit L"
{
    procedure l(): Text;
}

interface "XL OwnCallsHrootOmit X" extends "XL OwnCallsHrootOmit A", "XL OwnCallsHrootOmit L"
{
    procedure x(): Text;
    procedure own(): Text
    begin
        exit('own ' + this.l());
    end;
}

codeunit 50329 "XL OwnCallsHrootOmit I" implements "XL OwnCallsHrootOmit X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

codeunit 50380 "XL FlistEnFExtended K" implements "XL FlistEnFExtended FL"
{
    procedure fl(): Text
    begin
        exit('K.fl');
    end;

    procedure a(): Text
    begin
        exit('K.a');
    end;

    procedure b(): Text
    begin
        exit('K.b');
    end;
}

enumextension 50381 "XL FlistEnFExtended Ext" extends "XL FlistEnFExtended E"
{
    value(1; Mine)
    {
        Implementation = "XL FlistEnFExtended FL" = "XL FlistEnFExtended K";
    }
}

codeunit 50330 "XL FlistEnH J" implements "XL FlistEnH FL"
{
    procedure fl(): Text
    begin
        exit('J.fl');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;

    procedure b(): Text
    begin
        exit('J.b');
    end;
}

enum 50331 "XL FlistEnH E" implements "XL FlistEnH FL"
{
    Extensible = false;

    value(0; Plain)
    {
        Implementation = "XL FlistEnH FL" = "XL FlistEnH J";
    }
}

codeunit 50332 "XL Flist3 I" implements "XL Flist3 FL"
{
    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;

    procedure c(): Text
    begin
        exit('I.c');
    end;
}

interface "XL OneOverFlistEnH Y" extends "XL OneOverFlistEnH FL"
{
    procedure y(): Text;
}

codeunit 50333 "XL OneOverFlistEnH J" implements "XL OneOverFlistEnH Y"
{
    procedure y(): Text
    begin
        exit('J.y');
    end;

    procedure fl(): Text
    begin
        exit('J.fl');
    end;

    procedure a(): Text
    begin
        exit('J.a');
    end;

    procedure b(): Text
    begin
        exit('J.b');
    end;
}

enum 50334 "XL OneOverFlistEnH E" implements "XL OneOverFlistEnH Y"
{
    Extensible = false;

    value(0; Plain)
    {
        Implementation = "XL OneOverFlistEnH Y" = "XL OneOverFlistEnH J";
    }
}

interface "XL ListFlistH L"
{
    procedure l(): Text;
}

interface "XL ListFlistH X" extends "XL ListFlistH FL", "XL ListFlistH L"
{
    procedure x(): Text;
}

codeunit 50335 "XL ListFlistH I" implements "XL ListFlistH X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

codeunit 50336 "XL FlistOfFlist I" implements "XL FlistOfFlist FM"
{
    procedure fm(): Text
    begin
        exit('I.fm');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure c(): Text
    begin
        exit('I.c');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL FoneInList L"
{
    procedure l(): Text;
}

interface "XL FoneInList X" extends "XL FoneInList FO", "XL FoneInList L"
{
    procedure x(): Text;
}

codeunit 50337 "XL FoneInList I" implements "XL FoneInList X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure fo(): Text
    begin
        exit('I.fo');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;
}

interface "XL HoneInList L"
{
    procedure l(): Text;
}

interface "XL HoneInList Y" extends "XL HoneInList A"
{
    procedure y(): Text;
}

interface "XL HoneInList X" extends "XL HoneInList Y", "XL HoneInList L"
{
    procedure x(): Text;
}

codeunit 50338 "XL HoneInList I" implements "XL HoneInList X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;
}

codeunit 50339 "XL FlistFdefOmit I" implements "XL FlistFdefOmit FL"
{
    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure req(): Text
    begin
        exit('I.req');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL OwnOverFlistOmit Y" extends "XL OwnOverFlistOmit FL"
{
    procedure y(): Text;
    procedure own(): Text
    begin
        exit('default own');
    end;
}

codeunit 50340 "XL OwnOverFlistOmit I" implements "XL OwnOverFlistOmit Y"
{
    procedure y(): Text
    begin
        exit('I.y');
    end;

    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

codeunit 50341 "XL FlistOwnOmit I" implements "XL FlistOwnOmit FL"
{
    procedure fl(): Text
    begin
        exit('I.fl');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure b(): Text
    begin
        exit('I.b');
    end;
}

interface "XL HdefBesideFrootOmit L"
{
    procedure l(): Text;
    procedure own(): Text
    begin
        exit('default own');
    end;
}

interface "XL HdefBesideFrootOmit X" extends "XL HdefBesideFrootOmit A", "XL HdefBesideFrootOmit L"
{
    procedure x(): Text;
}

codeunit 50342 "XL HdefBesideFrootOmit I" implements "XL HdefBesideFrootOmit X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL FdefEnHOver L"
{
    procedure l(): Text;
}

interface "XL FdefEnHOver X" extends "XL FdefEnHOver D", "XL FdefEnHOver L"
{
    procedure x(): Text;
}

codeunit 50343 "XL FdefEnHOver J" implements "XL FdefEnHOver X"
{
    procedure x(): Text
    begin
        exit('J.x');
    end;

    procedure req(): Text
    begin
        exit('J.req');
    end;

    procedure def(): Text
    begin
        exit('J.def');
    end;

    procedure l(): Text
    begin
        exit('J.l');
    end;
}

enum 50344 "XL FdefEnHOver E" implements "XL FdefEnHOver X"
{
    Extensible = false;

    value(0; Plain)
    {
        Implementation = "XL FdefEnHOver X" = "XL FdefEnHOver J";
    }
}

interface "XL FdefOneBesideListOmit L"
{
    procedure l(): Text;
}

interface "XL FdefOneBesideListOmit X" extends "XL FdefOneBesideListOmit D", "XL FdefOneBesideListOmit L"
{
    procedure x(): Text;
}

interface "XL FdefOneBesideListOmit Z" extends "XL FdefOneBesideListOmit D"
{
    procedure z(): Text;
}

codeunit 50345 "XL FdefOneBesideListOmit I" implements "XL FdefOneBesideListOmit X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure req(): Text
    begin
        exit('I.req');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

codeunit 50346 "XL FdefOneBesideListOmit J" implements "XL FdefOneBesideListOmit Z"
{
    procedure z(): Text
    begin
        exit('J.z');
    end;

    procedure req(): Text
    begin
        exit('J.req');
    end;
}

interface "XL OwnAndFdefOver L"
{
    procedure l(): Text;
}

interface "XL OwnAndFdefOver X" extends "XL OwnAndFdefOver D", "XL OwnAndFdefOver L"
{
    procedure x(): Text;
    procedure own(): Text
    begin
        exit('default own');
    end;
}

codeunit 50347 "XL OwnAndFdefOver I" implements "XL OwnAndFdefOver X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure own(): Text
    begin
        exit('I.own');
    end;

    procedure req(): Text
    begin
        exit('I.req');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

interface "XL OwnCallsFrootOmit L"
{
    procedure l(): Text;
}

interface "XL OwnCallsFrootOmit X" extends "XL OwnCallsFrootOmit A", "XL OwnCallsFrootOmit L"
{
    procedure x(): Text;
    procedure own(): Text
    begin
        exit('own ' + this.a());
    end;
}

codeunit 50348 "XL OwnCallsFrootOmit I" implements "XL OwnCallsFrootOmit X"
{
    procedure x(): Text
    begin
        exit('I.x');
    end;

    procedure a(): Text
    begin
        exit('I.a');
    end;

    procedure l(): Text
    begin
        exit('I.l');
    end;
}

codeunit 50390 "XL Kept Tests"
{
    Subtype = Test;

    [Test]
    procedure ListFF()
    var
        S: Codeunit "XL ListFF I";
        V: Interface "XL ListFF X";
        B0: Interface "XL ListFF A";
        B1: Interface "XL ListFF B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.a(), 'I.a');
        Check(B1.b(), 'I.b');
    end;

    [Test]
    procedure ListFH()
    var
        S: Codeunit "XL ListFH I";
        V: Interface "XL ListFH X";
        B0: Interface "XL ListFH A";
        B1: Interface "XL ListFH L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.a(), 'I.a');
        Check(V.l(), 'I.l');
        Check(B0.a(), 'I.a');
        Check(B1.l(), 'I.l');
    end;

    [Test]
    procedure ListFFF()
    var
        S: Codeunit "XL ListFFF I";
        V: Interface "XL ListFFF X";
        B0: Interface "XL ListFFF A";
        B1: Interface "XL ListFFF B";
        B2: Interface "XL ListFFF C";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.x(), 'I.x');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(V.c(), 'I.c');
        Check(B0.a(), 'I.a');
        Check(B1.b(), 'I.b');
        Check(B2.c(), 'I.c');
    end;

    [Test]
    procedure ListFHEnumH()
    var
        S: Enum "XL ListFHEnumH E";
        V: Interface "XL ListFHEnumH X";
        B0: Interface "XL ListFHEnumH A";
        B1: Interface "XL ListFHEnumH L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'J.x');
        Check(V.a(), 'J.a');
        Check(V.l(), 'J.l');
        Check(B0.a(), 'J.a');
        Check(B1.l(), 'J.l');
    end;

    [Test]
    procedure OneOverList()
    var
        S: Codeunit "XL OneOverList I";
        V: Interface "XL OneOverList Y";
        B0: Interface "XL OneOverList X";
        B1: Interface "XL OneOverList A";
        B2: Interface "XL OneOverList L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.y(), 'I.y');
        Check(V.x(), 'I.x');
        Check(V.a(), 'I.a');
        Check(V.l(), 'I.l');
        Check(B0.x(), 'I.x');
        Check(B0.a(), 'I.a');
        Check(B0.l(), 'I.l');
        Check(B1.a(), 'I.a');
        Check(B2.l(), 'I.l');
    end;

    [Test]
    procedure ListOverHomelist()
    var
        S: Codeunit "XL ListOverHomelist I";
        V: Interface "XL ListOverHomelist X";
        B0: Interface "XL ListOverHomelist A";
        B1: Interface "XL ListOverHomelist K";
        B2: Interface "XL ListOverHomelist L";
        B3: Interface "XL ListOverHomelist M";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        B3 := V;
        Check(V.x(), 'I.x');
        Check(V.a(), 'I.a');
        Check(V.k(), 'I.k');
        Check(V.l(), 'I.l');
        Check(V.m(), 'I.m');
        Check(B0.a(), 'I.a');
        Check(B1.k(), 'I.k');
        Check(B1.l(), 'I.l');
        Check(B1.m(), 'I.m');
        Check(B2.l(), 'I.l');
        Check(B3.m(), 'I.m');
    end;

    [Test]
    procedure OneOverFrootBeside()
    var
        S: Codeunit "XL OneOverFrootBeside I";
        V: Interface "XL OneOverFrootBeside X";
        B0: Interface "XL OneOverFrootBeside A";
        B1: Interface "XL OneOverFrootBeside L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.a(), 'I.a');
        Check(V.l(), 'I.l');
        Check(B0.a(), 'I.a');
        Check(B1.l(), 'I.l');
    end;

    [Test]
    procedure HdiamondDirect()
    var
        S: Codeunit "XL HdiamondDirect I";
        V: Interface "XL HdiamondDirect X";
        B0: Interface "XL HdiamondDirect Y";
        B1: Interface "XL HdiamondDirect A";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.y(), 'I.y');
        Check(V.a(), 'I.a');
        Check(B0.y(), 'I.y');
        Check(B0.a(), 'I.a');
        Check(B1.a(), 'I.a');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

codeunit 50391 "XL Served Tests"
{
    Subtype = Test;

    [Test]
    procedure FlistCuH()
    var
        S: Codeunit "XL FlistCuH I";
        V: Interface "XL FlistCuH FL";
        B0: Interface "XL FlistCuH A";
        B1: Interface "XL FlistCuH B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.a(), 'I.a');
        Check(B1.b(), 'I.b');
    end;

    [Test]
    procedure FlistCuF()
    var
        S: Codeunit "XL FlistCuF I";
        V: Interface "XL FlistCuF FL";
        B0: Interface "XL FlistCuF A";
        B1: Interface "XL FlistCuF B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.a(), 'I.a');
        Check(B1.b(), 'I.b');
    end;

    [Test]
    procedure FlistEnF()
    var
        S: Enum "XL FlistEnF E";
        V: Interface "XL FlistEnF FL";
        B0: Interface "XL FlistEnF A";
        B1: Interface "XL FlistEnF B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.fl(), 'J.fl');
        Check(V.a(), 'J.a');
        Check(V.b(), 'J.b');
        Check(B0.a(), 'J.a');
        Check(B1.b(), 'J.b');
    end;

    [Test]
    procedure FchainCuH()
    var
        S: Codeunit "XL FchainCuH I";
        V: Interface "XL FchainCuH FC";
        B0: Interface "XL FchainCuH FL";
        B1: Interface "XL FchainCuH A";
        B2: Interface "XL FchainCuH B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.fc(), 'I.fc');
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.a(), 'I.a');
        Check(B2.b(), 'I.b');
    end;

    [Test]
    procedure FchainCuF()
    var
        S: Codeunit "XL FchainCuF I";
        V: Interface "XL FchainCuF FC";
        B0: Interface "XL FchainCuF FL";
        B1: Interface "XL FchainCuF A";
        B2: Interface "XL FchainCuF B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.fc(), 'I.fc');
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.a(), 'I.a');
        Check(B2.b(), 'I.b');
    end;

    [Test]
    procedure Fchain2()
    var
        S: Codeunit "XL Fchain2 I";
        V: Interface "XL Fchain2 FD";
        B0: Interface "XL Fchain2 FC";
        B1: Interface "XL Fchain2 FL";
        B2: Interface "XL Fchain2 A";
        B3: Interface "XL Fchain2 B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        B3 := V;
        Check(V.fd(), 'I.fd');
        Check(V.fc(), 'I.fc');
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.fc(), 'I.fc');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.fl(), 'I.fl');
        Check(B1.a(), 'I.a');
        Check(B1.b(), 'I.b');
        Check(B2.a(), 'I.a');
        Check(B3.b(), 'I.b');
    end;

    [Test]
    procedure OneOverFlist()
    var
        S: Codeunit "XL OneOverFlist I";
        V: Interface "XL OneOverFlist Y";
        B0: Interface "XL OneOverFlist FL";
        B1: Interface "XL OneOverFlist A";
        B2: Interface "XL OneOverFlist B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.y(), 'I.y');
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.a(), 'I.a');
        Check(B2.b(), 'I.b');
    end;

    [Test]
    procedure OneOverFchain()
    var
        S: Codeunit "XL OneOverFchain I";
        V: Interface "XL OneOverFchain Y";
        B0: Interface "XL OneOverFchain FC";
        B1: Interface "XL OneOverFchain FL";
        B2: Interface "XL OneOverFchain A";
        B3: Interface "XL OneOverFchain B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        B3 := V;
        Check(V.y(), 'I.y');
        Check(V.fc(), 'I.fc');
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.fc(), 'I.fc');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.fl(), 'I.fl');
        Check(B1.a(), 'I.a');
        Check(B1.b(), 'I.b');
        Check(B2.a(), 'I.a');
        Check(B3.b(), 'I.b');
    end;

    [Test]
    procedure TwoOverFlist()
    var
        S: Codeunit "XL TwoOverFlist I";
        V: Interface "XL TwoOverFlist Z";
        B0: Interface "XL TwoOverFlist Y";
        B1: Interface "XL TwoOverFlist FL";
        B2: Interface "XL TwoOverFlist A";
        B3: Interface "XL TwoOverFlist B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        B3 := V;
        Check(V.z(), 'I.z');
        Check(V.y(), 'I.y');
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.y(), 'I.y');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.fl(), 'I.fl');
        Check(B1.a(), 'I.a');
        Check(B1.b(), 'I.b');
        Check(B2.a(), 'I.a');
        Check(B3.b(), 'I.b');
    end;

    [Test]
    procedure ListOverOneOverFlist()
    var
        S: Codeunit "XL ListOverOneOverFlist I";
        V: Interface "XL ListOverOneOverFlist X";
        B0: Interface "XL ListOverOneOverFlist Y";
        B1: Interface "XL ListOverOneOverFlist L";
        B2: Interface "XL ListOverOneOverFlist FL";
        B3: Interface "XL ListOverOneOverFlist A";
        B4: Interface "XL ListOverOneOverFlist B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        B3 := V;
        B4 := V;
        Check(V.x(), 'I.x');
        Check(V.y(), 'I.y');
        Check(V.l(), 'I.l');
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.y(), 'I.y');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.l(), 'I.l');
        Check(B2.fl(), 'I.fl');
        Check(B2.a(), 'I.a');
        Check(B2.b(), 'I.b');
        Check(B3.a(), 'I.a');
        Check(B4.b(), 'I.b');
    end;

    [Test]
    procedure FlistsShareRoot()
    var
        S: Codeunit "XL FlistsShareRoot I";
        V: Interface "XL FlistsShareRoot FL";
        B0: Interface "XL FlistsShareRoot A";
        B1: Interface "XL FlistsShareRoot B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.a(), 'I.a');
        Check(B1.b(), 'I.b');
    end;

    [Test]
    procedure FlistBesideHlist()
    var
        S: Codeunit "XL FlistBesideHlist I";
        V: Interface "XL FlistBesideHlist X";
        B0: Interface "XL FlistBesideHlist A";
        B1: Interface "XL FlistBesideHlist B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.a(), 'I.a');
        Check(B1.b(), 'I.b');
    end;

    [Test]
    procedure FdefOmit()
    var
        S: Codeunit "XL FdefOmit I";
        V: Interface "XL FdefOmit X";
        B0: Interface "XL FdefOmit D";
        B1: Interface "XL FdefOmit L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.req(), 'I.req');
        Check(V.l(), 'I.l');
        Check(B0.req(), 'I.req');
        Check(B0.def(), 'default def');
        Check(B1.l(), 'I.l');
    end;

    [Test]
    procedure FdefOver()
    var
        S: Codeunit "XL FdefOver I";
        V: Interface "XL FdefOver X";
        B0: Interface "XL FdefOver D";
        B1: Interface "XL FdefOver L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.req(), 'I.req');
        Check(V.def(), 'I.def');
        Check(V.l(), 'I.l');
        Check(B0.req(), 'I.req');
        Check(B0.def(), 'I.def');
        Check(B1.l(), 'I.l');
    end;

    [Test]
    procedure FdefOneOverListOmit()
    var
        S: Codeunit "XL FdefOneOverListOmit I";
        V: Interface "XL FdefOneOverListOmit Y";
        B0: Interface "XL FdefOneOverListOmit X";
        B1: Interface "XL FdefOneOverListOmit D";
        B2: Interface "XL FdefOneOverListOmit L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.y(), 'I.y');
        Check(V.x(), 'I.x');
        Check(V.req(), 'I.req');
        Check(V.l(), 'I.l');
        Check(B0.x(), 'I.x');
        Check(B0.req(), 'I.req');
        Check(B0.l(), 'I.l');
        Check(B1.req(), 'I.req');
        Check(B1.def(), 'default def');
        Check(B2.l(), 'I.l');
    end;

    [Test]
    procedure Fdef2()
    var
        S: Codeunit "XL Fdef2 I";
        V: Interface "XL Fdef2 X";
        B0: Interface "XL Fdef2 D";
        B1: Interface "XL Fdef2 E2";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.req(), 'I.req');
        Check(V.e2req(), 'I.e2req');
        Check(B0.req(), 'I.req');
        Check(B0.def(), 'default def');
        Check(B1.e2req(), 'I.e2req');
        Check(B1.e2def(), 'default e2def');
    end;

    [Test]
    procedure OwnOmit()
    var
        S: Codeunit "XL OwnOmit I";
        V: Interface "XL OwnOmit X";
        B0: Interface "XL OwnOmit A";
        B1: Interface "XL OwnOmit L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.own(), 'default own');
        Check(V.a(), 'I.a');
        Check(V.l(), 'I.l');
        Check(B0.a(), 'I.a');
        Check(B1.l(), 'I.l');
    end;

    [Test]
    procedure OwnOver()
    var
        S: Codeunit "XL OwnOver I";
        V: Interface "XL OwnOver X";
        B0: Interface "XL OwnOver A";
        B1: Interface "XL OwnOver L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.own(), 'I.own');
        Check(V.a(), 'I.a');
        Check(V.l(), 'I.l');
        Check(B0.a(), 'I.a');
        Check(B1.l(), 'I.l');
    end;

    [Test]
    procedure OwnBelowOver()
    var
        S: Codeunit "XL OwnBelowOver I";
        V: Interface "XL OwnBelowOver Y";
        B0: Interface "XL OwnBelowOver X";
        B1: Interface "XL OwnBelowOver A";
        B2: Interface "XL OwnBelowOver L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.y(), 'I.y');
        Check(V.x(), 'I.x');
        Check(V.own(), 'I.own');
        Check(V.a(), 'I.a');
        Check(V.l(), 'I.l');
        Check(B0.x(), 'I.x');
        Check(B0.own(), 'I.own');
        Check(B0.a(), 'I.a');
        Check(B0.l(), 'I.l');
        Check(B1.a(), 'I.a');
        Check(B2.l(), 'I.l');
    end;

    [Test]
    procedure OwnCallsHrootOmit()
    var
        S: Codeunit "XL OwnCallsHrootOmit I";
        V: Interface "XL OwnCallsHrootOmit X";
        B0: Interface "XL OwnCallsHrootOmit A";
        B1: Interface "XL OwnCallsHrootOmit L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.own(), 'own I.l');
        Check(V.a(), 'I.a');
        Check(V.l(), 'I.l');
        Check(B0.a(), 'I.a');
        Check(B1.l(), 'I.l');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

codeunit 50392 "XL Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure FlistEnFExtended()
    var
        S: Enum "XL FlistEnFExtended E";
        V: Interface "XL FlistEnFExtended FL";
        B0: Interface "XL FlistEnFExtended A";
        B1: Interface "XL FlistEnFExtended B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.fl(), 'J.fl');
        Check(V.a(), 'J.a');
        Check(V.b(), 'J.b');
        Check(B0.a(), 'J.a');
        Check(B1.b(), 'J.b');
    end;

    [Test]
    procedure FlistEnFTwoListed()
    var
        S: Enum "XL FlistEnFTwoListed E";
        V: Interface "XL FlistEnFTwoListed FL";
        B0: Interface "XL FlistEnFTwoListed A";
        B1: Interface "XL FlistEnFTwoListed B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.fl(), 'J.fl');
        Check(V.a(), 'J.a');
        Check(V.b(), 'J.b');
        Check(B0.a(), 'J.a');
        Check(B1.b(), 'J.b');
    end;

    [Test]
    procedure FlistEnH()
    var
        S: Enum "XL FlistEnH E";
        V: Interface "XL FlistEnH FL";
        B0: Interface "XL FlistEnH A";
        B1: Interface "XL FlistEnH B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.fl(), 'J.fl');
        Check(V.a(), 'J.a');
        Check(V.b(), 'J.b');
        Check(B0.a(), 'J.a');
        Check(B1.b(), 'J.b');
    end;

    [Test]
    procedure Flist3()
    var
        S: Codeunit "XL Flist3 I";
        V: Interface "XL Flist3 FL";
        B0: Interface "XL Flist3 A";
        B1: Interface "XL Flist3 B";
        B2: Interface "XL Flist3 C";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(V.c(), 'I.c');
        Check(B0.a(), 'I.a');
        Check(B1.b(), 'I.b');
        Check(B2.c(), 'I.c');
    end;

    [Test]
    procedure OneOverFlistEnH()
    var
        S: Enum "XL OneOverFlistEnH E";
        V: Interface "XL OneOverFlistEnH Y";
        B0: Interface "XL OneOverFlistEnH FL";
        B1: Interface "XL OneOverFlistEnH A";
        B2: Interface "XL OneOverFlistEnH B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.y(), 'J.y');
        Check(V.fl(), 'J.fl');
        Check(V.a(), 'J.a');
        Check(V.b(), 'J.b');
        Check(B0.fl(), 'J.fl');
        Check(B0.a(), 'J.a');
        Check(B0.b(), 'J.b');
        Check(B1.a(), 'J.a');
        Check(B2.b(), 'J.b');
    end;

    [Test]
    procedure ListFlistH()
    var
        S: Codeunit "XL ListFlistH I";
        V: Interface "XL ListFlistH X";
        B0: Interface "XL ListFlistH FL";
        B1: Interface "XL ListFlistH L";
        B2: Interface "XL ListFlistH A";
        B3: Interface "XL ListFlistH B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        B3 := V;
        Check(V.x(), 'I.x');
        Check(V.fl(), 'I.fl');
        Check(V.l(), 'I.l');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.l(), 'I.l');
        Check(B2.a(), 'I.a');
        Check(B3.b(), 'I.b');
    end;

    [Test]
    procedure FlistOfFlist()
    var
        S: Codeunit "XL FlistOfFlist I";
        V: Interface "XL FlistOfFlist FM";
        B0: Interface "XL FlistOfFlist FL";
        B1: Interface "XL FlistOfFlist C";
        B2: Interface "XL FlistOfFlist A";
        B3: Interface "XL FlistOfFlist B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        B3 := V;
        Check(V.fm(), 'I.fm');
        Check(V.fl(), 'I.fl');
        Check(V.c(), 'I.c');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.c(), 'I.c');
        Check(B2.a(), 'I.a');
        Check(B3.b(), 'I.b');
    end;

    [Test]
    procedure FoneInList()
    var
        S: Codeunit "XL FoneInList I";
        V: Interface "XL FoneInList X";
        B0: Interface "XL FoneInList FO";
        B1: Interface "XL FoneInList L";
        B2: Interface "XL FoneInList A";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.x(), 'I.x');
        Check(V.fo(), 'I.fo');
        Check(V.l(), 'I.l');
        Check(V.a(), 'I.a');
        Check(B0.fo(), 'I.fo');
        Check(B0.a(), 'I.a');
        Check(B1.l(), 'I.l');
        Check(B2.a(), 'I.a');
    end;

    [Test]
    procedure HoneInList()
    var
        S: Codeunit "XL HoneInList I";
        V: Interface "XL HoneInList X";
        B0: Interface "XL HoneInList Y";
        B1: Interface "XL HoneInList L";
        B2: Interface "XL HoneInList A";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.x(), 'I.x');
        Check(V.y(), 'I.y');
        Check(V.l(), 'I.l');
        Check(V.a(), 'I.a');
        Check(B0.y(), 'I.y');
        Check(B0.a(), 'I.a');
        Check(B1.l(), 'I.l');
        Check(B2.a(), 'I.a');
    end;

    [Test]
    procedure FlistFdefOmit()
    var
        S: Codeunit "XL FlistFdefOmit I";
        V: Interface "XL FlistFdefOmit FL";
        B0: Interface "XL FlistFdefOmit D";
        B1: Interface "XL FlistFdefOmit B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.fl(), 'I.fl');
        Check(V.req(), 'I.req');
        Check(V.b(), 'I.b');
        Check(B0.req(), 'I.req');
        Check(B0.def(), 'default def');
        Check(B1.b(), 'I.b');
    end;

    [Test]
    procedure OwnOverFlistOmit()
    var
        S: Codeunit "XL OwnOverFlistOmit I";
        V: Interface "XL OwnOverFlistOmit Y";
        B0: Interface "XL OwnOverFlistOmit FL";
        B1: Interface "XL OwnOverFlistOmit A";
        B2: Interface "XL OwnOverFlistOmit B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        B2 := V;
        Check(V.y(), 'I.y');
        Check(V.own(), 'default own');
        Check(V.fl(), 'I.fl');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.fl(), 'I.fl');
        Check(B0.a(), 'I.a');
        Check(B0.b(), 'I.b');
        Check(B1.a(), 'I.a');
        Check(B2.b(), 'I.b');
    end;

    [Test]
    procedure FlistOwnOmit()
    var
        S: Codeunit "XL FlistOwnOmit I";
        V: Interface "XL FlistOwnOmit FL";
        B0: Interface "XL FlistOwnOmit A";
        B1: Interface "XL FlistOwnOmit B";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.fl(), 'I.fl');
        Check(V.own(), 'default own');
        Check(V.a(), 'I.a');
        Check(V.b(), 'I.b');
        Check(B0.a(), 'I.a');
        Check(B1.b(), 'I.b');
    end;

    [Test]
    procedure HdefBesideFrootOmit()
    var
        S: Codeunit "XL HdefBesideFrootOmit I";
        V: Interface "XL HdefBesideFrootOmit X";
        B0: Interface "XL HdefBesideFrootOmit A";
        B1: Interface "XL HdefBesideFrootOmit L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.a(), 'I.a');
        Check(V.l(), 'I.l');
        Check(B0.a(), 'I.a');
        Check(B1.l(), 'I.l');
        Check(B1.own(), 'default own');
    end;

    [Test]
    procedure FdefEnHOver()
    var
        S: Enum "XL FdefEnHOver E";
        V: Interface "XL FdefEnHOver X";
        B0: Interface "XL FdefEnHOver D";
        B1: Interface "XL FdefEnHOver L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'J.x');
        Check(V.req(), 'J.req');
        Check(V.def(), 'J.def');
        Check(V.l(), 'J.l');
        Check(B0.req(), 'J.req');
        Check(B0.def(), 'J.def');
        Check(B1.l(), 'J.l');
    end;

    [Test]
    procedure FdefOneBesideListOmit()
    var
        S: Codeunit "XL FdefOneBesideListOmit I";
        V: Interface "XL FdefOneBesideListOmit X";
        B0: Interface "XL FdefOneBesideListOmit D";
        B1: Interface "XL FdefOneBesideListOmit L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.req(), 'I.req');
        Check(V.l(), 'I.l');
        Check(B0.req(), 'I.req');
        Check(B0.def(), 'default def');
        Check(B1.l(), 'I.l');
    end;

    [Test]
    procedure OwnAndFdefOver()
    var
        S: Codeunit "XL OwnAndFdefOver I";
        V: Interface "XL OwnAndFdefOver X";
        B0: Interface "XL OwnAndFdefOver D";
        B1: Interface "XL OwnAndFdefOver L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.own(), 'I.own');
        Check(V.req(), 'I.req');
        Check(V.l(), 'I.l');
        Check(B0.req(), 'I.req');
        Check(B0.def(), 'default def');
        Check(B1.l(), 'I.l');
    end;

    [Test]
    procedure OwnCallsFrootOmit()
    var
        S: Codeunit "XL OwnCallsFrootOmit I";
        V: Interface "XL OwnCallsFrootOmit X";
        B0: Interface "XL OwnCallsFrootOmit A";
        B1: Interface "XL OwnCallsFrootOmit L";
    begin
        V := S;
        B0 := V;
        B1 := V;
        Check(V.x(), 'I.x');
        Check(V.own(), 'own I.a');
        Check(V.a(), 'I.a');
        Check(V.l(), 'I.l');
        Check(B0.a(), 'I.a');
        Check(B1.l(), 'I.l');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
