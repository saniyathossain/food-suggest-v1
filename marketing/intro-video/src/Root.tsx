import { Composition } from 'remotion';
import { Film } from './Film';
import { FPS, FRAMES } from './motion';

export const RemotionRoot: React.FC = () => (
  <>
    <Composition id="PathyaWide" component={Film} durationInFrames={FRAMES} fps={FPS} width={1920} height={1080} defaultProps={{ tall: false }} />
    <Composition id="PathyaTall" component={Film} durationInFrames={FRAMES} fps={FPS} width={1080} height={1920} defaultProps={{ tall: true }} />
  </>
);
