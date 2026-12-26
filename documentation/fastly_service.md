# fastly_service

Creates, activates, or purges a Fastly service.

## Actions

* `:create`
* `:activate_latest`
* `:purge_all`

## Properties

* `api_key`, `username`, `password` - Fastly authentication.

## Preview and lookup behaviour

Supply nonblank credentials. Chef checks these before loading the Fastly gem.
Each child resource looks up its service once and uses the same version for listing and creation.
Duplicate service names stop convergence before the resource can change a service.

With the client installed and the parent service present, why-run previews missing objects
without attempting to modify an object that was never created. A live creation that returns
no object raises an error identifying the failed API operation.
