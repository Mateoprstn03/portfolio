-- IT Knowledge Base Database
-- Links knowledge base (KB) articles to the help desk tickets they helped resolve,
-- so the team can see which articles earn their keep and which need rewriting.
-- Written in portable SQL: runs on SQL Server and SQLite without changes.

CREATE TABLE category (
    category_id   INT          PRIMARY KEY,
    name          VARCHAR(50)  NOT NULL UNIQUE
);

CREATE TABLE technician (
    technician_id INT          PRIMARY KEY,
    full_name     VARCHAR(100) NOT NULL,
    team          VARCHAR(50)  NOT NULL
);

CREATE TABLE kb_article (
    article_id    INT          PRIMARY KEY,
    title         VARCHAR(200) NOT NULL,
    category_id   INT          NOT NULL REFERENCES category (category_id),
    author_id     INT          NOT NULL REFERENCES technician (technician_id),
    published_on  DATE         NOT NULL,
    last_reviewed DATE         NOT NULL,
    status        VARCHAR(20)  NOT NULL DEFAULT 'Published'
                  CHECK (status IN ('Draft', 'Published', 'Retired'))
);

CREATE TABLE ticket (
    ticket_id          INT         PRIMARY KEY,
    category_id        INT         NOT NULL REFERENCES category (category_id),
    technician_id      INT         NOT NULL REFERENCES technician (technician_id),
    priority           VARCHAR(10) NOT NULL CHECK (priority IN ('Critical', 'High', 'Medium', 'Low')),
    opened_on          DATE        NOT NULL,
    resolution_minutes INT         NULL CHECK (resolution_minutes >= 0)   -- NULL = still open
);

-- Many-to-many: one ticket can use several articles; one article helps many tickets.
CREATE TABLE ticket_article (
    ticket_id   INT NOT NULL REFERENCES ticket (ticket_id),
    article_id  INT NOT NULL REFERENCES kb_article (article_id),
    was_helpful INT NOT NULL DEFAULT 1 CHECK (was_helpful IN (0, 1)),
    PRIMARY KEY (ticket_id, article_id)
);

CREATE INDEX ix_ticket_category ON ticket (category_id);
CREATE INDEX ix_ticket_article_article ON ticket_article (article_id);
