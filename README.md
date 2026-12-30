# ietf-rfc-9113

An independent implementation of IETF RFC 9113. Not affiliated with, endorsed by or certified by the IETF.

RFC 9113: HTTP/2, as far as a message and its errors go.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ietf-rfc-9113", branch: "main")`
- `.product(name: "IETF RFC 9113", package: "ietf-rfc-9113")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `IETF RFC 9113` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### IETF_RFC_9113

- `IETF.RFC.9113` (enum)
- `IETF.RFC.9113.Connection` (struct)
- `IETF.RFC.9113.Connection.Error` (enum)
- `IETF.RFC.9113.Connection.Event` (enum)
- `IETF.RFC.9113.Connection.Flood` (enum)
- `IETF.RFC.9113.Connection.Headers` (struct)
- `IETF.RFC.9113.Connection.Limits` (struct)
- `IETF.RFC.9113.Connection.Promise` (struct)
- `IETF.RFC.9113.Connection.Role` (enum)
- `IETF.RFC.9113.Connection.Step` (struct)
- `IETF.RFC.9113.Error` (enum)
- `IETF.RFC.9113.Error.Code` (struct)
- `IETF.RFC.9113.Field` (struct)
- `IETF.RFC.9113.Field.Block` (struct)
- `IETF.RFC.9113.Field.Block.Assembly` (struct)
- `IETF.RFC.9113.Field.Block.Completion` (enum)
- `IETF.RFC.9113.Field.Pseudo` (enum)
- `IETF.RFC.9113.Field.Section` (struct)
- `IETF.RFC.9113.Frame` (enum)
- `IETF.RFC.9113.Frame.Continuation` (struct)
- `IETF.RFC.9113.Frame.Data` (struct)
- `IETF.RFC.9113.Frame.Error` (struct)
- `IETF.RFC.9113.Frame.Error.Cause` (enum)
- `IETF.RFC.9113.Frame.Error.Scope` (enum)
- `IETF.RFC.9113.Frame.Flag` (struct)
- `IETF.RFC.9113.Frame.Goaway` (struct)
- `IETF.RFC.9113.Frame.Header` (struct)
- `IETF.RFC.9113.Frame.Headers` (struct)
- `IETF.RFC.9113.Frame.Kind` (struct)
- `IETF.RFC.9113.Frame.Padding` (struct)
- `IETF.RFC.9113.Frame.Ping` (struct)
- `IETF.RFC.9113.Frame.Ping.Acknowledgement` (enum)
- `IETF.RFC.9113.Frame.Ping.Opaque` (struct)
- `IETF.RFC.9113.Frame.Priority` (struct)
- `IETF.RFC.9113.Frame.Promise` (struct)
- `IETF.RFC.9113.Frame.Reader` (struct)
- `IETF.RFC.9113.Frame.Reading` (enum)
- `IETF.RFC.9113.Frame.Reset` (struct)
- `IETF.RFC.9113.Frame.Settings` (enum)
- `IETF.RFC.9113.Frame.Size` (struct)
- `IETF.RFC.9113.Frame.Unknown` (struct)
- `IETF.RFC.9113.Frame.Window` (struct)
- `IETF.RFC.9113.Frame.Window.Increment` (struct)
- `IETF.RFC.9113.Frame.Writer` (struct)
- `IETF.RFC.9113.Request` (struct)
- `IETF.RFC.9113.Request.Control` (enum)
- `IETF.RFC.9113.Request.Path` (enum)
- `IETF.RFC.9113.Setting` (struct)
- `IETF.RFC.9113.Setting.Identifier` (struct)
- `IETF.RFC.9113.Settings` (struct)
- `IETF.RFC.9113.Settings.Push` (enum)
- `IETF.RFC.9113.Stream` (enum)
- `IETF.RFC.9113.Stream.Action` (enum)
- `IETF.RFC.9113.Stream.End` (enum)
- `IETF.RFC.9113.Stream.ID` (struct)
- `IETF.RFC.9113.Stream.Priority` (struct)
- `IETF.RFC.9113.Stream.Priority.Exclusivity` (enum)
- `IETF.RFC.9113.Stream.Priority.Weight` (struct)
- `IETF.RFC.9113.Stream.State` (enum)
- `IETF.RFC.9113.Version` (enum)
- `IETF.RFC.9113.Window` (struct)
