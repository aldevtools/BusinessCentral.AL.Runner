dotnet
{
    assembly("System.Data")
    {
        type("System.Xml.XmlDataDocument"; NbOaXmlDataDocument) { }
    }
    assembly("System.Net.Requests")
    {
        type("System.Net.WebRequest"; NbOaWebRequest) { }
        type("System.Net.FileWebRequest"; NbOaFileWebRequest) { }
    }
    assembly("System.Net.WebHeaderCollection")
    {
        type("System.Net.WebHeaderCollection"; NbOaWebHeaders) { }
    }
    assembly("System.Collections.NonGeneric")
    {
        type("System.Collections.SortedList"; NbOaSortedList) { }
    }
    assembly("System.IO.Pipes")
    {
        type("System.IO.Pipes.AnonymousPipeServerStream"; NbOaPipeServer) { }
        type("System.IO.Pipes.PipeStream"; NbOaPipeStream) { }
    }
}

// The cells of corpus PR 1893 outside the XmlAttribute reads of "SO Tests": a measured cell each (assumption
// dotnet-one-accessor-override), then the shapes next to them that the probe did not measure (refused, as on main).
codeunit 51821 "SO Walk Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure DataDocInnerText_DataDocVariable()
    var
        Doc: DotNet NbOaXmlDataDocument;
    begin
        Doc := Doc.XmlDataDocument();
        Doc.LoadXml('<Cube><Rate>1.08</Rate><X>a&amp;b</X></Cube>');
        Check(Doc.InnerText, '1.08a&b');
        Check(Doc.InnerText(), '1.08a&b');
    end;

    [Test]
    procedure PipeReadMode_ServerVariable()
    var
        Pipe: DotNet NbOaPipeServer;
    begin
        Pipe := Pipe.AnonymousPipeServerStream();
        Check(Format(Pipe.ReadMode), 'Byte');
        Check(Format(Pipe.ReadMode()), 'Byte');
        Pipe.Dispose();
    end;

    [Test]
    procedure PipeReadMode_PipeStreamVariable()
    var
        Pipe: DotNet NbOaPipeServer;
        Stream: DotNet NbOaPipeStream;
    begin
        Pipe := Pipe.AnonymousPipeServerStream();
        Stream := Pipe;
        Check(Format(Stream.ReadMode), 'Byte');
        Check(Format(Stream.ReadMode()), 'Byte');
        Pipe.Dispose();
    end;

    [Test]
    procedure SyncCapacity_PropertyWrite()
    var
        List: DotNet NbOaSortedList;
        Sync: DotNet NbOaSortedList;
    begin
        List := List.SortedList();
        Sync := List.Synchronized(List);
        Sync.Capacity := 10;
        Check(Format(Sync.Capacity), '0');
        Check(Format(List.Capacity), '0');
    end;

    [Test]
    procedure SyncCapacity_CallWrite()
    var
        List: DotNet NbOaSortedList;
        Sync: DotNet NbOaSortedList;
    begin
        List := List.SortedList();
        Sync := List.Synchronized(List);
        Sync.Capacity(12);
        Check(Format(Sync.Capacity()), '0');
    end;

    [Test]
    procedure SyncCapacity_WriteBelowCount()
    var
        List: DotNet NbOaSortedList;
        Sync: DotNet NbOaSortedList;
    begin
        List := List.SortedList();
        Sync := List.Synchronized(List);
        Sync.Add('a', 1);
        Sync.Add('b', 2);
        asserterror Sync.Capacity := 1;
        Check(GetLastErrorText(), 'A call to System.Collections.SortedList+SyncSortedList.Capacity failed with this message: capacity was less than the current size. (Parameter ''value'')');
        Check(GetLastErrorCode(), 'DotNetInvoke:ArgumentOutOfRange');
    end;

    [Test]
    procedure ListCapacity_OwnSetter_Control()
    var
        List: DotNet NbOaSortedList;
    begin
        List := List.SortedList();
        List.Capacity := 10;
        Check(Format(List.Capacity), '10');
    end;
}

// Shapes next to the measured cells that the probe did not measure: each refuses, as main refused the member.
codeunit 51822 "SO Walk Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure DataDocInnerText_DocumentVariable()
    var
        Data: DotNet NbOaXmlDataDocument;
        Doc: DotNet NbSoXmlDocument;
        Got: Text;
    begin
        Data := Data.XmlDataDocument();
        Data.LoadXml('<Cube>x</Cube>');
        Doc := Data;
        Got := Doc.InnerText;
    end;

    [Test]
    procedure AttrInnerText_ChainedReceiver()
    var
        Doc: DotNet NbSoXmlDocument;
        Got: Text;
    begin
        Doc := Doc.XmlDocument();
        Doc.LoadXml('<Cube currency="USD"/>');
        Got := Doc.SelectSingleNode('/Cube/@currency').InnerText;
    end;

    [Test]
    procedure AttrInnerText_OtherLetterCase()
    var
        Doc: DotNet NbSoXmlDocument;
        Attr: DotNet NbSoXmlAttribute;
        Got: Text;
    begin
        Doc := Doc.XmlDocument();
        Doc.LoadXml('<Cube currency="USD"/>');
        Attr := Doc.SelectSingleNode('/Cube/@currency');
        Got := Attr.innertext;
    end;

    [Test]
    procedure Headers_FileVariable_OwnGetter_Control()
    var
        Req: DotNet NbOaFileWebRequest;
        Hdrs: DotNet NbOaWebHeaders;
    begin
        Req := Req.Create('file:///neighbor-10182-not-read.txt');
        Hdrs := Req.Headers;
        if Hdrs.Count() <> 0 then
            Error('count %1', Hdrs.Count());
    end;
}

// The FileWebRequest Headers cells of corpus PR 1893 (OneAccessorOverride.al:57-143): not served, the policy refuses the
// type before any member (touches the network), on main and head alike. Kept apart so no measured cell runs after them.
codeunit 51823 "SO Walk Policy Refused"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Headers_FileVariable_PropertyWrite()
    var
        Req: DotNet NbOaFileWebRequest;
        Hdrs: DotNet NbOaWebHeaders;
    begin
        Req := Req.Create('file:///neighbor-10182-not-read.txt');
        Hdrs := Hdrs.WebHeaderCollection();
        asserterror Req.Headers := Hdrs;
        Check(GetLastErrorText(), 'A call to System.Net.FileWebRequest.Headers failed with this message: This property is not implemented by this class.');
        Check(GetLastErrorCode(), 'DotNetInvoke:NotImplemented');
    end;

    [Test]
    procedure Headers_WebRequestVariable_CallWrite()
    var
        Req: DotNet NbOaWebRequest;
        Hdrs: DotNet NbOaWebHeaders;
    begin
        Req := Req.Create('file:///neighbor-10182-not-read.txt');
        Hdrs := Hdrs.WebHeaderCollection();
        asserterror Req.Headers(Hdrs);
        Check(GetLastErrorText(), 'A call to System.Net.FileWebRequest.Headers failed with this message: This property is not implemented by this class.');
        Check(GetLastErrorCode(), 'DotNetInvoke:NotImplemented');
    end;
}
