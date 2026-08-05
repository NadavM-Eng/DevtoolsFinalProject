# Devtools Final Project - Drupal

A reproducible Drupal glossary site for the Afeka Development Tools course. The
entire container infrastructure is defined in one Docker Compose file and is
operated through four assignment-required Bash scripts.

## Team

- Alice Raines
- Nadav Maharer
- Tomer Lanker

## Assignment

The project runs Drupal and MySQL in Docker containers on a shared network,
stores persistent data in volumes, creates course glossary content, backs up the
database and Drupal files, restores the site on another Linux machine, and
removes every Docker resource created by the project.

## Technologies

- Docker Engine and Docker Compose v2
- Drupal 11.4.4 from the official Drupal image
- MySQL 9.6.0 from the official MySQL image
- Drush for repeatable Drupal installation and content creation
- Bash, Git, gzip, tar, and SHA-256 checksums

The image tags remain latest because the assignment explicitly requires the
newest official images. The versions above are the versions validated on
August 6, 2026.

## Repository contents

~~~text
.
|-- docker-compose.yml
|-- setup.sh
|-- backup.sh
|-- restore.sh
|-- cleanup.sh
|-- backups/
|   |-- drupal-database.sql.gz
|   |-- drupal-sites.tar.gz
|   \-- SHA256SUMS
|-- .gitattributes
|-- .gitignore
\-- README.md
~~~

docker-compose.yml is the only container-definition file. The four scripts do
not create containers independently; they invoke this Compose project.

## Architecture

~~~text
Browser
  |
  | http://localhost:8080
  v
drupal-site:80
  |
  | devtools-net
  v
mysql-db:3306
~~~

Persistent Docker volumes:

- devtools-mysql-data: MySQL database files
- devtools-drupal-sites: Drupal settings and uploaded files
- devtools-drupal-vendor: initialization tooling used by Drush

## Prerequisites

Use a Linux machine with:

- Docker Engine running
- Docker Compose v2
- Bash
- Git
- gzip, tar, and sha256sum
- Free host ports 8080 and 3306

Docker Desktop with Git Bash can also be used for development on Windows. The
official assignment workflow should still be demonstrated on Linux.

## Fresh installation

1. Clone the repository and enter it:

   ~~~bash
   git clone https://github.com/NadavM-Eng/DevtoolsFinalProject.git
   cd DevtoolsFinalProject
   ~~~

2. Ensure the scripts are executable:

   ~~~bash
   chmod +x setup.sh backup.sh restore.sh cleanup.sh
   ~~~

3. Create and initialize the complete site:

   ~~~bash
   ./setup.sh
   ~~~

4. Open http://localhost:8080.

setup.sh pulls the official images and uses docker-compose.yml to create the
network, volumes, MySQL service, one-time Drupal initializer, and Drupal web
service. The initializer automatically installs Drupal, creates the site
configuration, creates team accounts, and imports the 46 supplied course terms
with their definitions. The script is idempotent and can be run again safely.

## Drupal configuration

| Setting | Value |
| --- | --- |
| Installation profile | Standard |
| Site name | The site of Alice Raines, Nadav Maharer and Tomer Lanker |
| Site URL | http://localhost:8080 |
| Database host | mysql-db |
| Database port | 3306 |
| Database name | drupal |
| Database user | drupaluser |
| Database password | devpass2026 |
| Database root password | my-secret-pw |
| Administrator | demoadmin |
| Administrator password | secretpass |

Team accounts alice, nadav, and tomer are also created with the local
demonstration password secretpass.

These credentials are required or derived from the course instructions and are
only suitable for a local classroom environment. Do not reuse them in a public
or production service.

## Content

Drupal contains a custom Term content type with a required long-text Definition
field. The initializer imports all 46 terms and definitions supplied in the
course glossary, without the Moodle author, date, or category metadata.

The Compose initializer checks for existing users and nodes before creating
them, so rerunning setup.sh does not duplicate content.

## Check running containers

~~~bash
docker compose ps --all
~~~

mysql-db and drupal-site should be healthy. drupal-init is expected to show
Exited (0) after it completes its one-time initialization work.

## Create a backup

Run:

~~~bash
./backup.sh
~~~

The script creates:

- backups/drupal-database.sql.gz
- backups/drupal-sites.tar.gz
- backups/SHA256SUMS

It runs mysqldump inside mysql-db, archives the Drupal sites volume, validates
both archives, and generates checksums. A partially written backup never
replaces the last successful backup.

## Restore on another Linux machine

1. Clone the repository and enter it.
2. Ensure the scripts are executable.
3. Run:

   ~~~bash
   ./restore.sh
   ~~~

restore.sh validates both checksums, starts a clean MySQL container, replaces
the database, restores the Drupal sites volume, starts Drupal, and waits for a
healthy response.

4. Open http://localhost:8080 and verify:

   - The expected site title appears.
   - demoadmin can log in.
   - The three team accounts exist.
   - The Term content type and all 46 imported terms exist.

## Remove the project

Interactive cleanup:

~~~bash
./cleanup.sh
~~~

Non-interactive cleanup:

~~~bash
./cleanup.sh --yes
~~~

The cleanup removes only this project's containers, network, named volumes, and
service images. It preserves the Git repository and backup files.

## Troubleshooting

### Port 8080 or 3306 is already in use

Stop the application using the port before running setup.sh. The port mappings
are assignment requirements and should not be changed in the submitted version.

### Drupal does not become healthy

Inspect the service logs:

~~~bash
docker compose logs --no-color --tail=100
~~~

Then run cleanup.sh --yes and retry setup.sh from a clean state.

### Restore reports a checksum failure

The backup was modified or corrupted. Obtain an unchanged copy from Git and do
not restore that archive.

## Verified workflow

The following workflow was tested successfully:

1. Fresh automated Drupal and MySQL setup.
2. HTTP 200 response on port 8080.
3. Verification of the administrator and three team accounts.
4. Verification of the Term content type, 46 imported terms, and definitions.
5. Database and Drupal-files backup with valid SHA-256 checksums.
6. Complete cleanup of project containers, images, network, and volumes.
7. Restoration from only the committed backup artifacts.
8. Re-verification of the site title, accounts, terms, and healthy HTTP page.
