package db

import (
	"log"

	"gorm.io/driver/postgres"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

// Connect opens the Neon/Postgres database at the given DSN, runs
// auto-migrations, and purges any legacy demo-seed rows so only real
// user content is served.
func Connect(dsn string) (*gorm.DB, error) {
	gormDB, err := gorm.Open(postgres.Open(dsn), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Silent),
	})
	if err != nil {
		return nil, err
	}

	if err := gormDB.AutoMigrate(
		&User{},
		&Portfolio{},
		&Version{},
		&Like{},
		&Comment{},
		&Roast{},
		&Notification{},
	); err != nil {
		return nil, err
	}

	purgeDemoData(gormDB)

	return gormDB, nil
}

// purgeDemoData permanently removes all rows that were created by the
// old seed function (flagged demo=true) so the app only shows content
// submitted by real users.  It cascades through versions, likes,
// comments, roasts and notifications before deleting portfolios and the
// demo user accounts themselves.
func purgeDemoData(gdb *gorm.DB) {
	// Collect demo portfolio IDs first.
	var portfolioIDs []uint
	gdb.Model(&Portfolio{}).Where("demo = ?", true).Pluck("id", &portfolioIDs)

	if len(portfolioIDs) > 0 {
		log.Printf("[db] purging %d demo portfolios and their related rows", len(portfolioIDs))
		gdb.Where("portfolio_id IN ?", portfolioIDs).Delete(&Notification{})
		gdb.Where("portfolio_id IN ?", portfolioIDs).Delete(&Roast{})
		gdb.Where("portfolio_id IN ?", portfolioIDs).Delete(&Comment{})
		gdb.Where("portfolio_id IN ?", portfolioIDs).Delete(&Like{})
		gdb.Where("portfolio_id IN ?", portfolioIDs).Delete(&Version{})
		gdb.Where("id IN ?", portfolioIDs).Delete(&Portfolio{})
	}

	// Remove demo user accounts (those whose email ends in @devfolio.dev).
	// Any user that only had demo portfolios is now orphaned — clean them up.
	var demoUserIDs []uint
	gdb.Model(&User{}).Where("email LIKE ?", "%@devfolio.dev").Pluck("id", &demoUserIDs)
	if len(demoUserIDs) > 0 {
		log.Printf("[db] purging %d demo user accounts", len(demoUserIDs))
		// Clean up any notifications referencing these actors.
		gdb.Where("actor_id IN ?", demoUserIDs).Delete(&Notification{})
		gdb.Where("user_id IN ?", demoUserIDs).Delete(&Notification{})
		gdb.Where("id IN ?", demoUserIDs).Delete(&User{})
	}
}
