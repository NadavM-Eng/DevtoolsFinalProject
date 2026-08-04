# DevtoolsFinalProject

# Docker Setup Notes
## Network
docker network create devtools-net

## MySQL container
docker run -d --name mysql-db -p 3306:3306 --network devtools-net -e MYSQL_DATABASE=drupal -e MYSQL_USER=drupaluser -e MYSQL_PASSWORD=devpass2026 -e MYSQL_ROOT_PASSWORD=my-secret-pw mysql:latest

## Drupal container
docker run -d --name drupal-site -p 8080:80 --network devtools-net drupal:latest

## Drupal installation
- Access at: http://localhost:8080
- Profile: Standard
- DB host: mysql-db, port 3306, db name: drupal
- DB user: drupaluser
- Site name: The site of Alice Raines, Nadav Maharer and Tomer Lanker 
- Admin account: demoadmin / secretpass

## Note
Standard profile in Drupal 11.4.4 (Docker image) failed to auto-create content types.
Manually created a "Term" content type with a "Definition" (Long text) field instead.

## Content added
- Docker Container
- API
- Git Branch
- Git Commit
- Unit Testing