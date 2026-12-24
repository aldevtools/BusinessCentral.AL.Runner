codeunit 50300 "LT NC Tests"
{
    Subtype = Test;

    local procedure Check(Shape: Code[50]; Expected: Text)
    var
        R: Record "LT NC Result";
    begin
        if not R.Get(Shape) then
            Error('no row');
        if R.Answer <> Expected then
            Error('%1', R.Answer);
    end;

    [Test]
    procedure CompanyCount()
    begin
        Check('COMPANYCOUNT', 'Yes');
    end;

    [Test]
    procedure BlankAppIsEmpty()
    begin
        Check('BLANKAPPISEMPTY', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppIsEmpty()
    begin
        Check('NAMEDAPPISEMPTY', 'No|No|No|No');
    end;

    [Test]
    procedure BlankCaptionIsEmpty()
    begin
        Check('BLANKCAPTIONISEMPTY', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionIsEmpty()
    begin
        Check('NAMEDCAPTIONISEMPTY', 'No|No|No|No');
    end;

    [Test]
    procedure NamedRecordIsEmpty()
    begin
        Check('NAMEDRECORDISEMPTY', 'No|No');
    end;

    [Test]
    procedure BlankAppCount()
    begin
        Check('BLANKAPPCOUNT', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppCount()
    begin
        Check('NAMEDAPPCOUNT', '2|2|1|1');
    end;

    [Test]
    procedure BlankCaptionCount()
    begin
        Check('BLANKCAPTIONCOUNT', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionCount()
    begin
        Check('NAMEDCAPTIONCOUNT', '2|2|1|1');
    end;

    [Test]
    procedure NamedRecordCount()
    begin
        Check('NAMEDRECORDCOUNT', '2|1');
    end;

    [Test]
    procedure BlankAppCountFiltered()
    begin
        Check('BLANKAPPCOUNTFILTERED', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppCountFiltered()
    begin
        Check('NAMEDAPPCOUNTFILTERED', '1|1|1|1');
    end;

    [Test]
    procedure BlankCaptionCountFiltered()
    begin
        Check('BLANKCAPTIONCOUNTFILTERED', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionCountFiltered()
    begin
        Check('NAMEDCAPTIONCOUNTFILTERED', '1|1|1|1');
    end;

    [Test]
    procedure NamedRecordCountFiltered()
    begin
        Check('NAMEDRECORDCOUNTFILTERED', '1|1');
    end;

    [Test]
    procedure BlankAppFindFirst()
    begin
        Check('BLANKAPPFINDFIRST', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppFindFirst()
    begin
        Check('NAMEDAPPFINDFIRST', 'Yes A/10|Yes A/10|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure BlankCaptionFindFirst()
    begin
        Check('BLANKCAPTIONFINDFIRST', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionFindFirst()
    begin
        Check('NAMEDCAPTIONFINDFIRST', 'Yes A/10|Yes A/10|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure NamedRecordFindFirst()
    begin
        Check('NAMEDRECORDFINDFIRST', 'Yes A/10|Yes C/30');
    end;

    [Test]
    procedure BlankAppFindLast()
    begin
        Check('BLANKAPPFINDLAST', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppFindLast()
    begin
        Check('NAMEDAPPFINDLAST', 'Yes B/20|Yes B/20|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure BlankCaptionFindLast()
    begin
        Check('BLANKCAPTIONFINDLAST', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionFindLast()
    begin
        Check('NAMEDCAPTIONFINDLAST', 'Yes B/20|Yes B/20|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure NamedRecordFindLast()
    begin
        Check('NAMEDRECORDFINDLAST', 'Yes B/20|Yes C/30');
    end;

    [Test]
    procedure BlankAppFindFirstChar()
    begin
        Check('BLANKAPPFINDFIRSTCHAR', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppFindFirstChar()
    begin
        Check('NAMEDAPPFINDFIRSTCHAR', 'Yes A/10|Yes A/10|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure BlankCaptionFindFirstChar()
    begin
        Check('BLANKCAPTIONFINDFIRSTCHAR', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionFindFirstChar()
    begin
        Check('NAMEDCAPTIONFINDFIRSTCHAR', 'Yes A/10|Yes A/10|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure NamedRecordFindFirstChar()
    begin
        Check('NAMEDRECORDFINDFIRSTCHAR', 'Yes A/10|Yes C/30');
    end;

    [Test]
    procedure BlankAppFindEquals()
    begin
        Check('BLANKAPPFINDEQUALS', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppFindEquals()
    begin
        Check('NAMEDAPPFINDEQUALS', 'Yes A/10|Yes A/10|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure BlankCaptionFindEquals()
    begin
        Check('BLANKCAPTIONFINDEQUALS', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionFindEquals()
    begin
        Check('NAMEDCAPTIONFINDEQUALS', 'Yes A/10|Yes A/10|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure NamedRecordFindEquals()
    begin
        Check('NAMEDRECORDFINDEQUALS', 'Yes A/10|Yes C/30');
    end;

    [Test]
    procedure BlankAppFindEqualsNone()
    begin
        Check('BLANKAPPFINDEQUALSNONE', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppFindEqualsNone()
    begin
        Check('NAMEDAPPFINDEQUALSNONE', 'No Z/0|No Z/0|No Z/0|No Z/0');
    end;

    [Test]
    procedure BlankCaptionFindEqualsNone()
    begin
        Check('BLANKCAPTIONFINDEQUALSNONE', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionFindEqualsNone()
    begin
        Check('NAMEDCAPTIONFINDEQUALSNONE', 'No Z/0|No Z/0|No Z/0|No Z/0');
    end;

    [Test]
    procedure NamedRecordFindEqualsNone()
    begin
        Check('NAMEDRECORDFINDEQUALSNONE', 'No Z/0|No Z/0');
    end;

    [Test]
    procedure BlankAppGet()
    begin
        Check('BLANKAPPGET', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppGet()
    begin
        Check('NAMEDAPPGET', 'Yes A/10|Yes A/10|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure BlankCaptionGet()
    begin
        Check('BLANKCAPTIONGET', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionGet()
    begin
        Check('NAMEDCAPTIONGET', 'Yes A/10|Yes A/10|Yes C/30|Yes C/30');
    end;

    [Test]
    procedure NamedRecordGet()
    begin
        Check('NAMEDRECORDGET', 'Yes A/10|Yes C/30');
    end;

    [Test]
    procedure BlankAppGetNone()
    begin
        Check('BLANKAPPGETNONE', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppGetNone()
    begin
        Check('NAMEDAPPGETNONE', 'No /0|No /0|No /0|No /0');
    end;

    [Test]
    procedure BlankCaptionGetNone()
    begin
        Check('BLANKCAPTIONGETNONE', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionGetNone()
    begin
        Check('NAMEDCAPTIONGETNONE', 'No /0|No /0|No /0|No /0');
    end;

    [Test]
    procedure NamedRecordGetNone()
    begin
        Check('NAMEDRECORDGETNONE', 'No /0|No /0');
    end;

    [Test]
    procedure BlankAppFindSet()
    begin
        Check('BLANKAPPFINDSET', 'error: You must choose a company before you can access the "LT NC Per Company" table.');
    end;

    [Test]
    procedure NamedAppFindSet()
    begin
        Check('NAMEDAPPFINDSET', 'Yes A/10 next=1 B/20 next=0|Yes A/10 next=1 B/20 next=0|Yes C/30 next=0|Yes C/30 next=0');
    end;

    [Test]
    procedure BlankCaptionFindSet()
    begin
        Check('BLANKCAPTIONFINDSET', 'error: You must choose a company before you can access the "Other Words" table.');
    end;

    [Test]
    procedure NamedCaptionFindSet()
    begin
        Check('NAMEDCAPTIONFINDSET', 'Yes A/10 next=1 B/20 next=0|Yes A/10 next=1 B/20 next=0|Yes C/30 next=0|Yes C/30 next=0');
    end;

    [Test]
    procedure NamedRecordFindSet()
    begin
        Check('NAMEDRECORDFINDSET', 'Yes A/10 next=1 B/20 next=0|Yes C/30 next=0');
    end;

    [Test]
    procedure BlankUserLoginIsEmpty()
    begin
        Check('BLANKUSERLOGINISEMPTY', 'error: You must choose a company before you can access the "User Login" table.');
    end;

    [Test]
    procedure NamedUserLoginIsEmpty()
    begin
        Check('NAMEDUSERLOGINISEMPTY', 'Yes|Yes|Yes|Yes');
    end;

    [Test]
    procedure BlankUserLoginCount()
    begin
        Check('BLANKUSERLOGINCOUNT', 'error: You must choose a company before you can access the "User Login" table.');
    end;

    [Test]
    procedure NamedUserLoginCount()
    begin
        Check('NAMEDUSERLOGINCOUNT', '0|0|0|0');
    end;

    [Test]
    procedure BlankUserLoginCountOtherGuid()
    begin
        Check('BLANKUSERLOGINCOUNTOTHERGUID', 'error: You must choose a company before you can access the "User Login" table.');
    end;

    [Test]
    procedure NamedUserLoginCountOtherGuid()
    begin
        Check('NAMEDUSERLOGINCOUNTOTHERGUID', '0|0|0|0');
    end;

    [Test]
    procedure BlankUserLoginFindFirst()
    begin
        Check('BLANKUSERLOGINFINDFIRST', 'error: You must choose a company before you can access the "User Login" table.');
    end;

    [Test]
    procedure NamedUserLoginFindFirst()
    begin
        Check('NAMEDUSERLOGINFINDFIRST', 'No|No|No|No');
    end;

    [Test]
    procedure BlankUserLoginFindEqualsSame()
    begin
        Check('BLANKUSERLOGINFINDEQUALSSAME', 'error: You must choose a company before you can access the "User Login" table.');
    end;

    [Test]
    procedure NamedUserLoginFindEqualsSame()
    begin
        Check('NAMEDUSERLOGINFINDEQUALSSAME', 'No|No|No|No');
    end;

    [Test]
    procedure BlankUserLoginFindFirstChar()
    begin
        Check('BLANKUSERLOGINFINDFIRSTCHAR', 'error: You must choose a company before you can access the "User Login" table.');
    end;

    [Test]
    procedure NamedUserLoginFindFirstChar()
    begin
        Check('NAMEDUSERLOGINFINDFIRSTCHAR', 'No|No|No|No');
    end;

    [Test]
    procedure BlankUserLoginGetSame()
    begin
        Check('BLANKUSERLOGINGETSAME', 'error: You must choose a company before you can access the "User Login" table.');
    end;

    [Test]
    procedure NamedUserLoginGetSame()
    begin
        Check('NAMEDUSERLOGINGETSAME', 'No|No|No|No');
    end;

    [Test]
    procedure BlankUserLoginFindSetFound()
    begin
        Check('BLANKUSERLOGINFINDSETFOUND', 'error: You must choose a company before you can access the "User Login" table.');
    end;

    [Test]
    procedure NamedUserLoginFindSetFound()
    begin
        Check('NAMEDUSERLOGINFINDSETFOUND', 'No|No|No|No');
    end;

    [Test]
    procedure NamedAccountingPeriodIsEmpty()
    begin
        Check('NAMEDACCOUNTINGPERIODISEMPTY', 'No');
    end;

    [Test]
    procedure NamedAccountingPeriodCount()
    begin
        Check('NAMEDACCOUNTINGPERIODCOUNT', '36');
    end;

    [Test]
    procedure NamedAccountingPeriodFindFirst()
    begin
        Check('NAMEDACCOUNTINGPERIODFINDFIRST', 'Yes');
    end;

    [Test]
    procedure NamedNoSeriesIsEmpty()
    begin
        Check('NAMEDNOSERIESISEMPTY', 'No');
    end;

    [Test]
    procedure NamedNoSeriesCount()
    begin
        Check('NAMEDNOSERIESCOUNT', '119');
    end;

    [Test]
    procedure NamedNoSeriesFindFirst()
    begin
        Check('NAMEDNOSERIESFINDFIRST', 'Yes');
    end;

    [Test]
    procedure UnmeasuredFindLastChar()
    begin
        Check('UNMEASUREDFINDLASTCHAR', 'Yes B/20');
    end;

    [Test]
    procedure UnmeasuredFindSetTrue()
    begin
        Check('UNMEASUREDFINDSETTRUE', 'Yes');
    end;

    [Test]
    procedure UnmeasuredNextTwo()
    begin
        Check('UNMEASUREDNEXTTWO', 'Yes 1');
    end;

    [Test]
    procedure UnmeasuredCalcSums()
    begin
        Check('UNMEASUREDCALCSUMS', '30');
    end;

    [Test]
    procedure UnmeasuredInsert()
    begin
        Check('UNMEASUREDINSERT', 'ok');
    end;

    [Test]
    procedure UnmeasuredModify()
    begin
        Check('UNMEASUREDMODIFY', 'ok');
    end;

    [Test]
    procedure UnmeasuredDeleteAll()
    begin
        Check('UNMEASUREDDELETEALL', 'ok');
    end;

    [Test]
    procedure TemporaryCount()
    begin
        Check('TEMPORARYCOUNT', '0');
    end;
}
