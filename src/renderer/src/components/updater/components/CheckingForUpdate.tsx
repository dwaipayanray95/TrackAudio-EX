import { useEffect } from 'react';
import { UpdateInfo } from 'electron-updater';

interface CheckingForUpdatesProps {
  onUpdatesFound: (update: UpdateInfo) => void;
  onNoUpdatesFound: () => void;
  onError: (title: string, message: string) => void;
}

const CheckingForUpdates = ({
  onUpdatesFound,
  onNoUpdatesFound,
  onError
}: CheckingForUpdatesProps) => {
  // Note: no Accessibility check on macOS. PTT key capture only needs the Input
  // Monitoring permission (requested by the native module), and recent macOS
  // releases no longer let regular apps into the Accessibility list.
  useEffect(() => {
    checkForUpdates();
  }, []);

  const checkForUpdates = () => {
    try {
      window.api.updater.checkForUpdates().catch((error: unknown) => {
        onError('Unknown Error!', 'An unknown error occurred while checking for updates.');
        console.error('Error checking for updates: ', error);
      });
      window.api.updater
        .onUpdateAvailable()
        .then((update) => {
          console.log('Update found: ', update);
          onUpdatesFound(update);
        })
        .catch(() => {
          onNoUpdatesFound();
        });

      window.api.updater
        .onUpdateNotAvailable()
        .then(() => {
          onNoUpdatesFound();
        })
        .catch(() => {
          onNoUpdatesFound();
        });
    } catch (error) {
      onNoUpdatesFound();
      console.error('Error checking for updates: ', error);
    }
  };

  return null;
};

export default CheckingForUpdates;
